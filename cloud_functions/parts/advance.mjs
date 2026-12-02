// ---- advance (one tap: Start work · Mark ready · Picked up)
// In:  { device_id, job_id, from: "received" | "in_progress" | "ready" }
// Out: { ok, job, moved, notified?, failed? } · NOT_FOUND · NOT_YOUR_SHOP · BAD_STEP
// `moved` is true only for the call that won the update (the phone tracks the step and shows the snackbar).
// ONE conditional UPDATE … WHERE status = <from> (spec §2 rule 5). Only the call that wins it moves the job,
// and only that call pushes the Ready notification (F5). A double tap, a retry or a second device gets the
// job as it is now and nothing is sent twice. The update, the job and its followers are one round trip.

export const handler = async (ctx) => {
  const b = input(ctx);
  if (!validId(b.device_id) || !validId(b.job_id) || !(b.from in NEXT)) return fail('BAD_INPUT');
  const to = NEXT[b.from];
  // Turning Ready records how many followers the push goes to (> 0 → "Maria was notified").
  const notifiedCount = to === 'ready' ? ', ready_notified = (SELECT COUNT(*) FROM followers f WHERE f.job_id = jobs.id)' : '';

  const [moved, jobRes, followersRes] = await batch(ctx, [
    [`UPDATE jobs SET status = ?, ${STAMP[to]} = ${NOW}${notifiedCount}
      WHERE id = ? AND status = ? AND shop_id IN (SELECT id FROM shops WHERE device_id = ?)`,
    [to, b.job_id, b.from, b.device_id]],
    [`SELECT ${JOB_COLUMNS} FROM jobs j JOIN shops s ON s.id = j.shop_id WHERE j.id = ?`, [b.job_id]],
    recipientsQuery(b.job_id),
  ]);
  const [j] = rowsOf(jobRes);
  if (!j) return fail('NOT_FOUND');
  if (j.owner !== b.device_id) return fail('NOT_YOUR_SHOP');

  if (writtenOf(moved) === 0) {
    // Someone (this phone, a moment ago) already moved it. Behind `from` means the tap is out of step.
    return STATUSES.indexOf(j.status) < STATUSES.indexOf(to) ? fail('BAD_STEP', { job: jobJson(j) }) : { ok: true, job: jobJson(j), moved: false };
  }
  if (to !== 'ready') return { ok: true, job: jobJson(j), moved: true };
  const { notified, failed } = await fanOut(ctx, 'ready', j, rowsOf(followersRes));
  return { ok: true, job: jobJson(j), moved: true, notified, failed };
};

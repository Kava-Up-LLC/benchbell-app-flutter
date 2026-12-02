// ---- notify (the relay)
// In:  { job_id, kind: "ready" | "reminder", relay_secret }
// Out: { ok, notified, failed } · FORBIDDEN
// ctx.appambit.push only reaches phones of the AppAmbit app the function runs in, and Benchbell has one app per
// platform. So the function that pushes calls THIS function in the other app for the followers on that
// platform (spec §4.1). Phones never call it: it needs RELAY_SECRET, which only lives in secrets.

export const handler = async (ctx) => {
  const b = input(ctx);
  const expected = ctx.secrets?.RELAY_SECRET ?? ctx.env?.RELAY_SECRET;
  if (!expected || b.relay_secret !== expected) return fail('FORBIDDEN');
  if (!validId(b.job_id) || !['ready', 'reminder'].includes(b.kind)) return fail('BAD_INPUT');
  const platform = thisPlatform(ctx);
  if (!platform) return fail('BAD_INPUT');
  const [jobRes, followersRes] = await batch(ctx, [
    [`SELECT ${PUBLIC_COLUMNS} FROM jobs j JOIN shops s ON s.id = j.shop_id WHERE j.id = ?`, [b.job_id]],
    recipientsQuery(b.job_id, platform),
  ]);
  const [j] = rowsOf(jobRes);
  if (!j) return fail('NOT_FOUND');
  const { notified, failed } = await pushEach(ctx, rowsOf(followersRes), pushMessage(b.kind, j),
    { open: 'job', id: String(j.id), kind: b.kind });
  return { ok: true, notified, failed };
};

// ---- follow (the customer's side; no account, only the code)
// In:  { device_id, action: "peek" | "add" | "list", code?, platform }
// Out: peek { ok, job: PublicJob } — the "Found your repair" card · NOT_FOUND
//      add  { ok, job: PublicJob } — saves this phone's consumer id + platform for push; again = no-op
//      list { ok, jobs: [PublicJob] } — runs the lazy reminder check first, refreshes the push address
// The shop's phone never follows its own jobs (FORBIDDEN).

const JOB_BY_CODE = `SELECT ${PUBLIC_COLUMNS}, s.device_id AS owner FROM jobs j JOIN shops s ON s.id = j.shop_id
  WHERE j.code = ?`;

const peek = async (ctx, b) => {
  const code = cleanCode(b.code);
  if (code.length !== CODE_LENGTH) return fail('NOT_FOUND');
  const [j] = await q(ctx, JOB_BY_CODE, [code]);
  return j ? { ok: true, job: publicJson(j) } : fail('NOT_FOUND');
};

const add = async (ctx, b) => {
  const code = cleanCode(b.code);
  if (code.length !== CODE_LENGTH) return fail('NOT_FOUND');
  const [, found] = await batch(ctx, [
    [`INSERT INTO followers (job_id, device_id, platform, consumer_id, followed_at)
      SELECT j.id, ?, ?, ?, ${NOW} FROM jobs j JOIN shops s ON s.id = j.shop_id
      WHERE j.code = ? AND s.device_id <> ?
      ON CONFLICT (job_id, device_id) DO UPDATE SET
        platform = excluded.platform,
        consumer_id = COALESCE(excluded.consumer_id, followers.consumer_id)`,
    [b.device_id, platformOf(ctx, b.platform), consumerId(ctx), code, b.device_id]],
    [JOB_BY_CODE, [code]],
  ]);
  const [j] = rowsOf(found);
  if (!j) return fail('NOT_FOUND');
  if (j.owner === b.device_id) return fail('FORBIDDEN');
  return { ok: true, job: publicJson(j) };
};

// The customer's phone calls this every 5 s, so it is one batch: keep the push address current, the
// reminders due for these jobs (lazy check), and the jobs. Newest followed first.
const list = async (ctx, b) => {
  const [, dueRes, jobsRes] = await batch(ctx, [
    [`UPDATE followers SET consumer_id = COALESCE(?, consumer_id), platform = COALESCE(?, platform)
      WHERE device_id = ?`, [consumerId(ctx), PLATFORMS.includes(b.platform) ? b.platform : null, b.device_id]],
    dueQuery(ctx, { followerDevice: b.device_id }),
    [`SELECT ${PUBLIC_COLUMNS} FROM followers f JOIN jobs j ON j.id = f.job_id JOIN shops s ON s.id = j.shop_id
      WHERE f.device_id = ? ORDER BY f.followed_at DESC, f.rowid DESC LIMIT 50`, [b.device_id]],
  ]);
  await remindQuietly(ctx, rowsOf(dueRes));
  return { ok: true, jobs: rowsOf(jobsRes).map(publicJson) };
};

export const handler = async (ctx) => {
  const b = input(ctx);
  if (!validId(b.device_id)) return fail('BAD_INPUT');
  switch (b.action) {
    case 'peek': return peek(ctx, b);
    case 'add': return add(ctx, b);
    case 'list': return list(ctx, b);
    default: return fail('BAD_INPUT');
  }
};

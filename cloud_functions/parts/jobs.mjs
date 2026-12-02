// ---- jobs (the shop's side)
// In:  { device_id, action: "create" | "list" | "get", job_id?, customer_name?, item?, problem?, filter? }
// Out: create { ok, job } — the code is drawn here. The phone sends its own job_id, so a Create repeated after a
//        timeout returns the saved job (no second row).
//      list   { ok, shop, jobs, counts: { all, received, in_progress, ready, picked_up } } — runs the lazy
//        reminder check first (spec §4.1)
//      get    { ok, job, followers } — only the shop's own jobs

const FILTERS = ['all', ...STATUSES];

const JOB_BY_ID = `SELECT ${JOB_COLUMNS} FROM jobs j JOIN shops s ON s.id = j.shop_id WHERE j.id = ?`;

const create = async (ctx, b) => {
  const customer = oneLine(b.customer_name, 1, 40);
  const item = oneLine(b.item, 1, 40);
  const problem = oneLine(b.problem, 1, 120);
  if (!customer || !item || !problem) return fail('BAD_INPUT');
  if (b.job_id != null && !validId(b.job_id)) return fail('BAD_INPUT');
  const id = b.job_id ?? randomUUID();

  // The code is UNIQUE: on the (very rare) clash, draw again. The insert and the read are one round trip.
  for (let attempt = 0; attempt < 6; attempt++) {
    let inserted;
    let found;
    try {
      [inserted, found] = await batch(ctx, [
        [`INSERT INTO jobs (id, shop_id, code, customer_name, item, problem, status, created_at)
          SELECT ?, s.id, ?, ?, ?, ?, 'received', ${NOW} FROM shops s WHERE s.device_id = ?
          ON CONFLICT (id) DO NOTHING`, [id, newCode(), customer, item, problem, b.device_id]],
        [JOB_BY_ID, [id]],
      ]);
      writtenOf(inserted); // throws the code clash, if there was one
    } catch (e) {
      if (/unique/i.test(String(e?.message ?? e)) && /code/i.test(String(e?.message ?? e))) continue;
      throw e;
    }
    const [j] = rowsOf(found);
    if (!j) return fail('NOT_FOUND'); // this phone has no shop
    if (j.owner !== b.device_id) return fail('NOT_YOUR_SHOP');
    return { ok: true, job: jobJson(j) };
  }
  return fail('BAD_INPUT');
};

// The shop's phone calls this every 5 s, so all its reads go in ONE batch: the shop, the reminders due
// (lazy check), the list and the counts. Only a due reminder (rare) needs more round trips.
const list = async (ctx, b) => {
  const filter = b.filter ?? 'all';
  if (!FILTERS.includes(filter)) return fail('BAD_INPUT');
  const [shopRes, dueRes, jobsRes, countsRes] = await batch(ctx, [
    ['SELECT id, name FROM shops WHERE device_id = ?', [b.device_id]],
    dueQuery(ctx, { shopDevice: b.device_id }),
    [`SELECT ${JOB_COLUMNS} FROM jobs j JOIN shops s ON s.id = j.shop_id
      WHERE s.device_id = ? ${filter === 'all' ? '' : 'AND j.status = ?'}
      ORDER BY CASE j.status WHEN 'picked_up' THEN 1 ELSE 0 END, j.created_at DESC, j.rowid DESC LIMIT 100`,
    filter === 'all' ? [b.device_id] : [b.device_id, filter]],
    [`SELECT j.status, COUNT(*) AS n FROM jobs j JOIN shops s ON s.id = j.shop_id
      WHERE s.device_id = ? GROUP BY j.status`, [b.device_id]],
  ]);
  const [shop] = rowsOf(shopRes);
  if (!shop) return fail('NOT_FOUND');
  await remindQuietly(ctx, rowsOf(dueRes));
  const counts = { all: 0, received: 0, in_progress: 0, ready: 0, picked_up: 0 };
  for (const { status, n } of rowsOf(countsRes)) {
    if (status in counts) counts[status] = Number(n);
    counts.all += Number(n);
  }
  return { ok: true, shop: { id: shop.id, name: shop.name }, jobs: rowsOf(jobsRes).map(jobJson), counts };
};

const get = async (ctx, b) => {
  if (!validId(b.job_id)) return fail('BAD_INPUT');
  const [j] = await q(ctx, JOB_BY_ID, [b.job_id]);
  if (!j) return fail('NOT_FOUND');
  if (j.owner !== b.device_id) return fail('NOT_YOUR_SHOP');
  return { ok: true, job: jobJson(j), followers: Number(j.followers_count ?? 0) };
};

export const handler = async (ctx) => {
  const b = input(ctx);
  if (!validId(b.device_id)) return fail('BAD_INPUT');
  switch (b.action) {
    case 'create': return create(ctx, b);
    case 'list': return list(ctx, b);
    case 'get': return get(ctx, b);
    default: return fail('BAD_INPUT');
  }
};

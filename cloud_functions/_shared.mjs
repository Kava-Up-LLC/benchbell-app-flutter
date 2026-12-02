// The block every Benchbell function carries. Cloud Code deploys one file per function, so this is
// copied verbatim into shop.mjs, jobs.mjs, advance.mjs, follow.mjs, check_reminders.mjs and notify.mjs
// by `make.mjs`. Edit it here and run `node cloud_functions/make.mjs` — never edit the copies by hand.
import { randomUUID } from 'node:crypto';

// db() answers { results: [{ columns, rows, ... }] } with positional rows. Turn them into objects.
const rowsOf = (r) => {
  if (!r) return [];
  if (r.error) throw Object.assign(new Error(String(r.error)), { code: 'db_error' });
  return (r.rows ?? []).map((row) =>
    Array.isArray(row) ? Object.fromEntries(r.columns.map((c, i) => [c, row[i]])) : row,
  );
};
// rows_written also counts index entries (a one-row UPDATE of an indexed column reports 2), so a conditional
// UPDATE by id "won" when it is > 0, never "=== 1" (Handbaton, 2026-11-27).
const writtenOf = (r) => {
  if (r?.error) throw Object.assign(new Error(String(r.error)), { code: 'db_error' });
  return Number(r?.rows_written ?? 0);
};
const input = (ctx) => ctx.req?.body ?? ctx.req ?? ctx.event ?? {};
const q = async (ctx, sql, params = []) => rowsOf((await ctx.appambit.db(sql, params))?.results?.[0]);
// Several statements in ONE database round trip ([[sql, params], ...] -> the raw results, one per statement).
// AppAmbit stalls calls whose database work overlaps another call's (spec §4.1), so every call spends as
// little time there as it can: one batch, statements run in order, a later SELECT sees an earlier UPDATE.
const batch = async (ctx, statements) => {
  const res = await ctx.appambit.batch(statements.map(([sql, params]) => ({ sql, params })), false);
  return res?.results ?? [];
};
// The database clock, never the phone. Milliseconds keep two jobs made in the same second in order.
const NOW = "strftime('%Y-%m-%d %H:%M:%f','now')";
const iso = (t) => (t ? `${String(t).replace(' ', 'T')}Z` : null);
const fail = (error, extra = {}) => ({ ok: false, error, ...extra });
const log = (ctx, ...a) => ctx.log?.(...a);

const validId = (v) => typeof v === 'string' && /^[A-Za-z0-9-]{8,64}$/.test(v);
// A trimmed one-line string of min..max characters, or null when the value isn't one.
const oneLine = (v, min, max) => {
  if (typeof v !== 'string') return null;
  const t = v.replace(/\s+/g, ' ').trim();
  return t.length >= min && t.length <= max ? t : null;
};

// Job codes (spec §2 rule 3): 6 characters, no 0/O/1/I/L. Entering one ignores case and spaces.
const CODE_CHARS = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
const CODE_LENGTH = 6;
const cleanCode = (v) => (typeof v === 'string' ? v.toUpperCase().replace(/[^A-Z0-9]/g, '') : '');
const newCode = () => {
  let code = '';
  for (let i = 0; i < CODE_LENGTH; i++) code += CODE_CHARS[Math.floor(Math.random() * CODE_CHARS.length)];
  return code;
};

// Statuses only move forward, one step per tap (spec §2 rule 5).
const STATUSES = ['received', 'in_progress', 'ready', 'picked_up'];
const NEXT = { received: 'in_progress', in_progress: 'ready', ready: 'picked_up' };
const STAMP = { in_progress: 'started_at', ready: 'ready_at', picked_up: 'picked_up_at' };
const PLATFORMS = ['ios', 'android'];

// 3 days = 4320 normally, 2 for the test (spec §2 F6). A Cloud Code env var.
const reminderMinutes = (ctx) => {
  const n = Number(ctx.env?.REMINDER_MINUTES ?? ctx.secrets?.REMINDER_MINUTES ?? 4320);
  return Number.isFinite(n) && n > 0 ? n : 4320;
};
const thisPlatform = (ctx) => {
  const p = String(ctx.env?.PLATFORM ?? ctx.secrets?.PLATFORM ?? '').toLowerCase();
  return PLATFORMS.includes(p) ? p : null;
};
const consumerId = (ctx) => (ctx.consumer?.id == null ? null : String(ctx.consumer.id));
// The phone says which platform it is; the app the function runs in is the fallback.
const platformOf = (ctx, v) => (PLATFORMS.includes(v) ? v : thisPlatform(ctx) ?? 'ios');

// ---- jobs as the phones see them

// What the shop sees (spec §6 `Job`). `owner` is the shop phone's device id: never sent to a phone.
const JOB_COLUMNS = `j.id, j.code, j.customer_name, j.item, j.problem, j.status, j.created_at, j.started_at,
  j.ready_at, j.picked_up_at, j.ready_notified, s.device_id AS owner, s.name AS shop_name,
  (SELECT COUNT(*) FROM followers f WHERE f.job_id = j.id) AS followers_count`;

const jobJson = (j) => ({
  id: j.id,
  code: j.code,
  customer_name: j.customer_name,
  item: j.item,
  problem: j.problem,
  status: j.status,
  created_at: iso(j.created_at),
  started_at: iso(j.started_at),
  ready_at: iso(j.ready_at),
  picked_up_at: iso(j.picked_up_at),
  followers_count: Number(j.followers_count ?? 0),
  // "Maria was notified · 11:42 am": the Ready push went to at least one follower, at the moment it turned Ready.
  notified_at: Number(j.ready_notified ?? 0) > 0 ? iso(j.ready_at) : null,
});

// What a customer sees (spec §6 `PublicJob`): never the customer's name — anyone with the code can read it.
const PUBLIC_COLUMNS = `j.id, j.code, j.item, j.problem, j.status, s.name AS shop_name, j.created_at, j.started_at,
  j.ready_at, j.picked_up_at`;

const publicJson = (j) => ({
  id: j.id,
  code: j.code,
  item: j.item,
  problem: j.problem,
  status: j.status,
  shop_name: j.shop_name,
  created_at: iso(j.created_at),
  started_at: iso(j.started_at),
  ready_at: iso(j.ready_at),
  picked_up_at: iso(j.picked_up_at),
});

// ---- push (spec §4.1): this app pushes its own platform, the other app's `notify` pushes the rest

const API = 'https://appambit.com/api';
const RELAY_DEVICE = 'benchbell-relay';

const pushMessage = (kind, j) => ({
  title: 'Benchbell',
  body: kind === 'reminder'
    ? `Reminder: your ${j.item} is still waiting for you at ${j.shop_name}.`
    : `Your ${j.item} is ready for pickup at ${j.shop_name}.`,
});

// The followers a push goes to: [sql, params] for a batch. With [platform], only that platform's phones.
const recipientsQuery = (jobId, platform = null) => {
  let sql = `SELECT consumer_id, platform FROM followers
             WHERE job_id = ? AND consumer_id IS NOT NULL AND consumer_id <> ''`;
  const params = [jobId];
  if (platform) {
    sql += ' AND platform = ?';
    params.push(platform);
  }
  return [sql, params];
};

// How long one push may take before it counts as failed. The first push after a cold start once never
// answered (Handbaton, 2026-11-27). The relay gets a little longer: the other app's notify waits for its pushes.
const pushWait = (ctx) => Number(ctx.env?.PUSH_WAIT_MS) || 10000;
const within = (ms, promise) => {
  let timer;
  const late = new Promise((_resolve, reject) => {
    timer = setTimeout(() => reject(Object.assign(new Error('timed out'), { code: 'timeout' })), ms);
  });
  return Promise.race([promise, late]).finally(() => clearTimeout(timer));
};

// All the pushes run at the same time.
const pushEach = async (ctx, list, message, data) => {
  const sent = await Promise.all(list.map(async ({ consumer_id: id }) => {
    try {
      const n = Number(id);
      await within(pushWait(ctx), ctx.appambit.push({ ...message, data, consumer_id: Number.isFinite(n) ? n : id }));
      return true;
    } catch (e) {
      log(ctx, 'push failed', String(e?.code ?? e?.message ?? e));
      return false;
    }
  }));
  const notified = sent.filter(Boolean).length;
  return { notified, failed: sent.length - notified };
};

const postJson = async (url, body, token, ms) => {
  const res = await fetch(url, {
    method: 'POST',
    signal: AbortSignal.timeout(ms),
    headers: {
      'Content-Type': 'application/json',
      Accept: 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    body: JSON.stringify(body),
  });
  if (!res.ok) throw Object.assign(new Error(`HTTP ${res.status}`), { code: `relay_http_${res.status}` });
  return res.json();
};

// Asks the other platform's AppAmbit app to push its followers: a consumer token for that app (one fixed
// "relay" consumer), then its `notify` function with RELAY_SECRET. The Handbaton relay.
const relay = async (ctx, kind, jobId) => {
  const appKey = ctx.secrets?.OTHER_APP_KEY ?? ctx.env?.OTHER_APP_KEY;
  const secret = ctx.secrets?.RELAY_SECRET ?? ctx.env?.RELAY_SECRET;
  if (!appKey || !secret) throw Object.assign(new Error('relay not configured'), { code: 'relay_not_configured' });
  const consumer = await postJson(`${API}/consumer`, {
    app_key: appKey, app_version: '1.0.0', device_id: RELAY_DEVICE, user_id: RELAY_DEVICE,
    device_model: 'Cloud Code relay', os: 'relay', country: 'US', language: 'en',
  }, null, pushWait(ctx));
  const res = await postJson(`${API}/fn/notify`, { job_id: jobId, kind, relay_secret: secret }, consumer.token,
    Math.round(pushWait(ctx) * 1.2));
  if (res?.ok !== true) throw Object.assign(new Error('relay refused'), { code: String(res?.error ?? 'relay_refused') });
  return { notified: Number(res.notified ?? 0), failed: Number(res.failed ?? 0) };
};

// The whole push for one job: [all] are its followers (already read in the caller's batch). This platform
// directly, the other one through the relay, in parallel.
const fanOut = async (ctx, kind, j, all) => {
  const message = pushMessage(kind, j);
  const data = { open: 'job', id: String(j.id), kind };
  const mine = thisPlatform(ctx);
  if (!mine) {
    log(ctx, 'PLATFORM not set: pushing every follower from this app');
    return pushEach(ctx, all, message, data);
  }
  const here = all.filter((r) => r.platform === mine);
  const away = all.filter((r) => r.platform !== mine);
  const results = await Promise.all([
    pushEach(ctx, here, message, data),
    away.length === 0 ? { notified: 0, failed: 0 } : relay(ctx, kind, j.id).catch((e) => {
      log(ctx, 'relay failed', String(e?.code ?? e?.message ?? e));
      return { notified: 0, failed: away.length };
    }),
  ]);
  return {
    notified: results.reduce((n, r) => n + r.notified, 0),
    failed: results.reduce((n, r) => n + r.failed, 0),
  };
};

// ---- the reminder (spec §2 rule 8), shared by check_reminders, every `jobs` list and every `follow` list

// Whole seconds between two database times. Integer math on purpose: julianday() is a float, and
// "3 minutes" came out as 2.9999… → 2 in Handbaton's tests.
const secondsSince = (col) => `(CAST(strftime('%s','now') AS INTEGER) - CAST(strftime('%s', ${col}) AS INTEGER))`;

// The jobs whose reminder is due: [sql, params] for a batch. Scoped to one shop (its phone polls the list)
// or to the jobs one customer phone follows; no scope = every job (the schedule).
const dueQuery = (ctx, { shopDevice = null, followerDevice = null } = {}) => {
  let sql = `SELECT j.id FROM jobs j
             WHERE j.status = 'ready' AND j.reminder_sent_at IS NULL AND ${secondsSince('j.ready_at')} >= ? * 60`;
  const params = [reminderMinutes(ctx)];
  if (shopDevice) {
    sql += ' AND j.shop_id IN (SELECT id FROM shops WHERE device_id = ?)';
    params.push(shopDevice);
  }
  if (followerDevice) {
    sql += ' AND j.id IN (SELECT job_id FROM followers WHERE device_id = ?)';
    params.push(followerDevice);
  }
  return [sql, params];
};

// Claims each due job with ONE conditional UPDATE (two checks at once never remind twice; a job picked up
// in the meantime is skipped) and pushes its followers. Claim + read in one round trip. Answers how many.
const remindDue = async (ctx, due) => {
  let reminded = 0;
  for (const { id } of due) {
    const [claim, jobRes, followersRes] = await batch(ctx, [
      [`UPDATE jobs SET reminder_sent_at = ${NOW}
        WHERE id = ? AND reminder_sent_at IS NULL AND status = 'ready'`, [id]],
      [`SELECT ${PUBLIC_COLUMNS} FROM jobs j JOIN shops s ON s.id = j.shop_id WHERE j.id = ?`, [id]],
      recipientsQuery(id),
    ]);
    if (writtenOf(claim) === 0) continue; // another check (or Picked up) got there first
    reminded++;
    const [j] = rowsOf(jobRes);
    if (j) await fanOut(ctx, 'reminder', j, rowsOf(followersRes));
  }
  return reminded;
};

// The lazy check (spec §4.1: schedules did not fire in this team). Never fails the list it rides on.
const remindQuietly = async (ctx, due) => {
  if (due.length === 0) return;
  try {
    await remindDue(ctx, due);
  } catch (e) {
    log(ctx, 'reminder check failed', String(e?.code ?? e?.message ?? e));
  }
};

// node --test cloud_functions/*.test.mjs
// Against a real in-memory SQLite with BenchbellDb's schema and two fake AppAmbit apps (iOS + Android)
// that share it, like the real ones. The relay is a fake `fetch` that runs the other app's `notify`.
import { test, beforeEach, afterEach } from 'node:test';
import assert from 'node:assert/strict';
import { fakeApp, newDb } from './fake_ctx.mjs';
import * as shop from './shop.mjs';
import * as jobs from './jobs.mjs';
import * as advance from './advance.mjs';
import * as follow from './follow.mjs';
import * as checkReminders from './check_reminders.mjs';
import * as notify from './notify.mjs';

const SHOP = 'device-shop-0000001'; // iPhone: Fix-It Corner
const OTHER_SHOP = 'device-shop-0000002'; // Android: another shop
const MARIA = 'device-maria-000003'; // Android customer
const LUIS = 'device-luis-0000004'; // iPhone customer
const CONSUMER = { [SHOP]: 11, [OTHER_SHOP]: 12, [MARIA]: 21, [LUIS]: 22 };
const PLATFORM = { [SHOP]: 'ios', [OTHER_SHOP]: 'android', [MARIA]: 'android', [LUIS]: 'ios' };
const CODE_RE = /^[ABCDEFGHJKMNPQRSTUVWXYZ2-9]{6}$/;

let db, ios, android, apps, realFetch, relayCalls;

beforeEach(() => {
  db = newDb();
  ios = fakeApp({ db, platform: 'ios' });
  android = fakeApp({ db, platform: 'android' });
  apps = { ios, android };
  relayCalls = [];
  realFetch = globalThis.fetch;
  // The other app, as seen from Cloud Code: POST /api/consumer gives a token, POST /api/fn/notify runs notify there.
  const tokens = {};
  globalThis.fetch = async (url, init) => {
    const body = JSON.parse(init.body);
    const json = (v) => ({ ok: true, status: 200, json: async () => v });
    if (url.endsWith('/api/consumer')) {
      const app = body.app_key === 'key-of-the-android-app' ? android : ios;
      const token = `token-${app.platform}`;
      tokens[token] = app;
      return json({ token });
    }
    if (url.endsWith('/api/fn/notify')) {
      const app = tokens[init.headers.Authorization.replace('Bearer ', '')];
      relayCalls.push({ to: app.platform, kind: body.kind });
      return json(await notify.handler(app.ctxFor(body)));
    }
    throw new Error(`unexpected fetch ${url}`);
  };
});
afterEach(() => {
  globalThis.fetch = realFetch;
});

// Each phone calls through the AppAmbit app of its own platform, as itself.
const call = (fn, device, body) =>
  fn.handler(apps[PLATFORM[device]].ctxFor({ device_id: device, platform: PLATFORM[device], ...body },
    { id: CONSUMER[device] }));

let jobSeq = 0;
const newJobId = () => `job-${String(++jobSeq).padStart(8, '0')}`;

// Fix-It Corner on the iPhone, Maria's iPhone 13.
const setup = async () => {
  const s = await call(shop, SHOP, { action: 'create', name: 'Fix-It Corner' });
  assert.equal(s.ok, true);
  const c = await call(jobs, SHOP, {
    action: 'create', job_id: newJobId(), customer_name: 'Maria', item: 'iPhone 13', problem: 'Broken screen, touch works',
  });
  assert.equal(c.ok, true);
  return c.job;
};
const step = (job, from, device = SHOP) => call(advance, device, { job_id: job.id, from });
const ageReady = (jobId, minutes) =>
  db.prepare(`UPDATE jobs SET ready_at = strftime('%Y-%m-%d %H:%M:%f','now', ?) WHERE id = ?`).run(`-${minutes} minutes`, jobId);
const pushes = () => [...ios.pushes, ...android.pushes];

test('shop: created once per phone; creating again returns the same shop; empty or long names are refused', async () => {
  const a = await call(shop, SHOP, { action: 'create', name: '  Fix-It   Corner ' });
  assert.equal(a.ok, true);
  assert.equal(a.shop.name, 'Fix-It Corner');
  const again = await call(shop, SHOP, { action: 'create', name: 'Another name' });
  assert.deepEqual(again.shop, a.shop);
  assert.deepEqual((await call(shop, SHOP, { action: 'get' })).shop, a.shop);
  assert.equal((await call(shop, OTHER_SHOP, { action: 'get' })).error, 'NOT_FOUND');
  for (const name of ['', '   ', 'x'.repeat(41), 42]) {
    assert.equal((await call(shop, OTHER_SHOP, { action: 'create', name })).error, 'BAD_INPUT', String(name));
  }
});

test('code: 6 characters, never 0/O/1/I/L, unique', async () => {
  await call(shop, SHOP, { action: 'create', name: 'Fix-It Corner' });
  const codes = new Set();
  for (let i = 0; i < 60; i++) {
    const c = await call(jobs, SHOP, { action: 'create', job_id: newJobId(), customer_name: 'Ana', item: `Phone ${i}`, problem: 'x' });
    assert.equal(c.ok, true);
    assert.match(c.job.code, CODE_RE);
    codes.add(c.job.code);
  }
  assert.equal(codes.size, 60);
});

test('create: a new job is Received with a code; fields are required and bounded', async () => {
  const job = await setup();
  assert.equal(job.status, 'received');
  assert.equal(job.customer_name, 'Maria');
  assert.equal(job.item, 'iPhone 13');
  assert.equal(job.problem, 'Broken screen, touch works');
  assert.equal(job.followers_count, 0);
  assert.equal(job.notified_at, null);
  assert.ok(job.created_at.endsWith('Z'));
  const base = { action: 'create', customer_name: 'Ana', item: 'Toaster', problem: 'Sparks' };
  for (const bad of [{ customer_name: '' }, { item: ' ' }, { problem: '' }, { customer_name: 'x'.repeat(41) },
    { item: 'x'.repeat(41) }, { problem: 'x'.repeat(121) }, { job_id: 'bad id!' }]) {
    const r = await call(jobs, SHOP, { ...base, job_id: newJobId(), ...bad });
    assert.equal(r.error, 'BAD_INPUT', JSON.stringify(bad));
  }
  // A phone with no shop can't create jobs.
  const r = await call(jobs, OTHER_SHOP, { ...base, job_id: newJobId() });
  assert.equal(r.error, 'NOT_FOUND');
});

test('create: the same job_id sent again (a retry after a timeout) returns the same job, one row', async () => {
  await call(shop, SHOP, { action: 'create', name: 'Fix-It Corner' });
  const id = newJobId();
  const body = { action: 'create', job_id: id, customer_name: 'Maria', item: 'iPhone 13', problem: 'Broken screen' };
  const [a, b] = await Promise.all([call(jobs, SHOP, body), call(jobs, SHOP, body)]);
  const c = await call(jobs, SHOP, body);
  assert.equal(a.ok && b.ok && c.ok, true);
  assert.equal(a.job.code, b.job.code);
  assert.equal(a.job.code, c.job.code);
  assert.equal(db.prepare('SELECT COUNT(*) AS n FROM jobs').get().n, 1);
  // Another shop sending the same id doesn't get Maria's job.
  await call(shop, OTHER_SHOP, { action: 'create', name: 'Mower Town' });
  assert.equal((await call(jobs, OTHER_SHOP, body)).error, 'NOT_YOUR_SHOP');
});

test('only the shop phone that owns a job can read it, list it and move it', async () => {
  const job = await setup();
  await call(shop, OTHER_SHOP, { action: 'create', name: 'Mower Town' });
  assert.equal((await call(jobs, OTHER_SHOP, { action: 'get', job_id: job.id })).error, 'NOT_YOUR_SHOP');
  assert.equal((await step(job, 'received', OTHER_SHOP)).error, 'NOT_YOUR_SHOP');
  assert.equal((await step(job, 'received', MARIA)).error, 'NOT_YOUR_SHOP');
  assert.deepEqual((await call(jobs, OTHER_SHOP, { action: 'list' })).jobs, []);
  assert.equal(db.prepare('SELECT status FROM jobs WHERE id = ?').get(job.id).status, 'received');
  assert.equal((await call(jobs, MARIA, { action: 'list' })).error, 'NOT_FOUND');
  assert.equal((await step({ id: 'job-missing-0001' }, 'received')).error, 'NOT_FOUND');
});

test('statuses move forward one step per tap, with the database time; a repeated tap moves nothing', async () => {
  const job = await setup();
  const started = await step(job, 'received');
  assert.equal(started.job.status, 'in_progress');
  assert.equal(started.moved, true);
  assert.ok(started.job.started_at);
  // The same tap again (double tap / retry): the job as it is now.
  const again = await step(job, 'received');
  assert.deepEqual({ ok: again.ok, status: again.job.status, moved: again.moved }, { ok: true, status: 'in_progress', moved: false });
  // A step from a status the job hasn't reached yet is out of step.
  const skip = await step(job, 'ready');
  assert.equal(skip.error, 'BAD_STEP');
  assert.equal(skip.job.status, 'in_progress');
  assert.equal((await step(job, 'in_progress')).job.status, 'ready');
  const picked = await step(job, 'ready');
  assert.equal(picked.job.status, 'picked_up');
  assert.ok(picked.job.picked_up_at);
  // Nothing after Picked up, and never back.
  assert.equal((await step(job, 'picked_up')).error, 'BAD_INPUT');
  assert.equal((await step(job, 'received')).job.status, 'picked_up');
});

test('list: jobs with counts per status and a filter; picked up go last', async () => {
  const maria = await setup();
  const mower = (await call(jobs, SHOP, { action: 'create', job_id: newJobId(), customer_name: 'Luis', item: 'Lawn mower', problem: "Won't start" })).job;
  const coffee = (await call(jobs, SHOP, { action: 'create', job_id: newJobId(), customer_name: 'Ana', item: 'Coffee machine', problem: 'Leaks water' })).job;
  await step(maria, 'received');
  await step(coffee, 'received');
  await step(coffee, 'in_progress');
  await step(coffee, 'ready');
  const all = await call(jobs, SHOP, { action: 'list' });
  assert.equal(all.ok, true);
  assert.deepEqual(all.shop.name, 'Fix-It Corner');
  assert.deepEqual(all.counts, { all: 3, received: 1, in_progress: 1, ready: 0, picked_up: 1 });
  assert.deepEqual(all.jobs.map((j) => j.item), ['Lawn mower', 'iPhone 13', 'Coffee machine']);
  const received = await call(jobs, SHOP, { action: 'list', filter: 'received' });
  assert.deepEqual(received.jobs.map((j) => j.id), [mower.id]);
  assert.deepEqual(received.counts, all.counts);
  assert.equal((await call(jobs, SHOP, { action: 'list', filter: 'late' })).error, 'BAD_INPUT');
  // The list is one database round trip (spec §4.1).
  const before = ios.trips.n;
  await call(jobs, SHOP, { action: 'list' });
  assert.equal(ios.trips.n - before, 1);
});

test('follow: peek and add by code ignore case and spaces; the customer never sees the customer name', async () => {
  const job = await setup();
  const messy = `${job.code.slice(0, 3).toLowerCase()} ${job.code.slice(3).toLowerCase()}`;
  const peek = await call(follow, MARIA, { action: 'peek', code: messy });
  assert.equal(peek.ok, true);
  assert.deepEqual(Object.keys(peek.job).sort(),
    ['code', 'created_at', 'id', 'item', 'picked_up_at', 'problem', 'ready_at', 'shop_name', 'started_at', 'status']);
  assert.equal(peek.job.shop_name, 'Fix-It Corner');
  assert.equal('customer_name' in peek.job, false);
  assert.equal(db.prepare('SELECT COUNT(*) AS n FROM followers').get().n, 0, 'peek follows nothing');

  const add = await call(follow, MARIA, { action: 'add', code: messy });
  assert.deepEqual(add.job, peek.job);
  // Following again is a no-op.
  await call(follow, MARIA, { action: 'add', code: job.code });
  const rows = db.prepare('SELECT device_id, platform, consumer_id FROM followers').all().map((r) => ({ ...r }));
  assert.deepEqual(rows, [{ device_id: MARIA, platform: 'android', consumer_id: '21' }]);
  assert.equal((await call(jobs, SHOP, { action: 'get', job_id: job.id })).followers, 1);

  const list = await call(follow, MARIA, { action: 'list' });
  assert.deepEqual(list.jobs.map((j) => j.code), [job.code]);
});

test('follow: a wrong code, a QR payload sent as a code, or the shop following its own job are refused', async () => {
  const job = await setup();
  for (const code of ['AAAAAA', 'ABC', '', null, `benchbell:${job.code}`]) {
    assert.equal((await call(follow, MARIA, { action: 'peek', code })).error, 'NOT_FOUND', String(code));
    assert.equal((await call(follow, MARIA, { action: 'add', code })).error, 'NOT_FOUND', String(code));
  }
  assert.equal((await call(follow, SHOP, { action: 'add', code: job.code })).error, 'FORBIDDEN');
  assert.equal(db.prepare('SELECT COUNT(*) AS n FROM followers').get().n, 0);
});

test('Mark ready pushes every follower once, on both platforms (Android through the relay)', async () => {
  const job = await setup();
  await call(follow, MARIA, { action: 'add', code: job.code }); // Android
  await call(follow, LUIS, { action: 'add', code: job.code }); // iPhone
  await step(job, 'received');
  const ready = await step(job, 'in_progress');
  assert.equal(ready.ok, true);
  assert.equal(ready.job.status, 'ready');
  assert.deepEqual({ notified: ready.notified, failed: ready.failed }, { notified: 2, failed: 0 });
  assert.equal(ready.job.notified_at, ready.job.ready_at);
  assert.deepEqual(ios.pushes.map((p) => p.consumer_id), [22]);
  assert.deepEqual(android.pushes.map((p) => p.consumer_id), [21]);
  assert.deepEqual(relayCalls, [{ to: 'android', kind: 'ready' }]);
  for (const p of pushes()) {
    assert.equal(p.title, 'Benchbell');
    assert.equal(p.body, 'Your iPhone 13 is ready for pickup at Fix-It Corner.');
    assert.deepEqual(p.data, { open: 'job', id: job.id, kind: 'ready' });
  }
  // Start work and Picked up never push.
  await step(job, 'ready');
  assert.equal(pushes().length, 2);
});

test('two Mark ready at the same time: one moves the job, one push round, not two', async () => {
  const job = await setup();
  await call(follow, MARIA, { action: 'add', code: job.code });
  await call(follow, LUIS, { action: 'add', code: job.code });
  await step(job, 'received');
  const [a, b] = await Promise.all([step(job, 'in_progress'), step(job, 'in_progress')]);
  assert.equal(a.ok && b.ok, true);
  assert.equal([a, b].filter((r) => r.notified != null).length, 1);
  assert.deepEqual([a.moved, b.moved].sort(), [false, true]);
  assert.equal(pushes().length, 2);
  assert.equal(relayCalls.length, 1);
});

test('Mark ready with no followers: no push, no "notified"; a follower who comes later sees Ready', async () => {
  const job = await setup();
  await step(job, 'received');
  const ready = await step(job, 'in_progress');
  assert.deepEqual({ notified: ready.notified, failed: ready.failed }, { notified: 0, failed: 0 });
  assert.equal(ready.job.notified_at, null);
  assert.equal(relayCalls.length, 0);
  const late = await call(follow, MARIA, { action: 'add', code: job.code });
  assert.equal(late.job.status, 'ready');
  assert.ok(late.job.ready_at);
  assert.equal(pushes().length, 0);
});

test('a push that fails or hangs counts as failed; the job still moves', async () => {
  ios = fakeApp({ db, platform: 'ios', pushHangs: true });
  android = fakeApp({ db, platform: 'android', pushFails: true });
  apps = { ios, android };
  const job = await setup();
  await call(follow, MARIA, { action: 'add', code: job.code });
  await call(follow, LUIS, { action: 'add', code: job.code });
  await step(job, 'received');
  const ready = await step(job, 'in_progress');
  assert.equal(ready.job.status, 'ready');
  assert.deepEqual({ notified: ready.notified, failed: ready.failed }, { notified: 0, failed: 2 });
});

test('reminder: once after REMINDER_MINUTES, to both platforms; never twice, never before', async () => {
  const job = await setup();
  await call(follow, MARIA, { action: 'add', code: job.code });
  await call(follow, LUIS, { action: 'add', code: job.code });
  await step(job, 'received');
  await step(job, 'in_progress');
  ios.pushes.length = 0;
  android.pushes.length = 0;
  relayCalls.length = 0;

  ageReady(job.id, 1); // 1 of 2 minutes
  assert.deepEqual(await checkReminders.handler(ios.ctxFor({})), { ok: true, reminded: 0 });
  ageReady(job.id, 2);
  // Two checks at the same time (the schedule and a list): one reminder.
  const [a, b] = await Promise.all([checkReminders.handler(ios.ctxFor({})), checkReminders.handler(android.ctxFor({}))]);
  assert.equal(a.reminded + b.reminded, 1);
  assert.deepEqual(pushes().map((p) => p.consumer_id).sort(), [21, 22]);
  for (const p of pushes()) {
    assert.equal(p.body, 'Reminder: your iPhone 13 is still waiting for you at Fix-It Corner.');
    assert.equal(p.data.kind, 'reminder');
  }
  assert.deepEqual(await checkReminders.handler(ios.ctxFor({})), { ok: true, reminded: 0 });
  assert.equal(pushes().length, 2);
});

test('reminder: never for a job picked up first', async () => {
  const job = await setup();
  await call(follow, MARIA, { action: 'add', code: job.code });
  await step(job, 'received');
  await step(job, 'in_progress');
  await step(job, 'ready');
  ageReady(job.id, 10);
  android.pushes.length = 0;
  assert.deepEqual(await checkReminders.handler(ios.ctxFor({})), { ok: true, reminded: 0 });
  await call(jobs, SHOP, { action: 'list' });
  await call(follow, MARIA, { action: 'list' });
  assert.equal(pushes().length, 0);
});

test('the lazy check: the shop list and the customer list send a due reminder (schedules may never fire)', async () => {
  const job = await setup();
  await call(follow, MARIA, { action: 'add', code: job.code });
  await step(job, 'received');
  await step(job, 'in_progress');
  android.pushes.length = 0;
  ageReady(job.id, 3);
  const list = await call(follow, MARIA, { action: 'list' });
  assert.equal(list.ok, true);
  assert.equal(android.pushes.length, 1);
  assert.equal(android.pushes[0].data.kind, 'reminder');
  await call(jobs, SHOP, { action: 'list' });
  assert.equal(android.pushes.length, 1, 'still once');

  // The shop's list alone also sends it.
  const second = (await call(jobs, SHOP, { action: 'create', job_id: newJobId(), customer_name: 'Ana', item: 'Toaster', problem: 'Sparks' })).job;
  await call(follow, MARIA, { action: 'add', code: second.code });
  await step(second, 'received');
  await step(second, 'in_progress');
  ageReady(second.id, 3);
  android.pushes.length = 0;
  await call(jobs, SHOP, { action: 'list' });
  assert.deepEqual(android.pushes.map((p) => p.body), ['Reminder: your Toaster is still waiting for you at Fix-It Corner.']);
});

test('follow list refreshes the push address (consumer id) and platform', async () => {
  const job = await setup();
  await call(follow, MARIA, { action: 'add', code: job.code });
  db.prepare('UPDATE followers SET consumer_id = NULL').run();
  await call(follow, MARIA, { action: 'list' });
  assert.equal(db.prepare('SELECT consumer_id FROM followers').get().consumer_id, '21');
});

test('notify: refuses a wrong or missing secret; pushes only its own platform', async () => {
  const job = await setup();
  await call(follow, MARIA, { action: 'add', code: job.code });
  await call(follow, LUIS, { action: 'add', code: job.code });
  assert.equal((await notify.handler(android.ctxFor({ job_id: job.id, kind: 'ready', relay_secret: 'nope' }))).error, 'FORBIDDEN');
  assert.equal((await notify.handler(android.ctxFor({ job_id: job.id, kind: 'ready' }))).error, 'FORBIDDEN');
  assert.equal(pushes().length, 0);
  const ok = await notify.handler(android.ctxFor({ job_id: job.id, kind: 'ready', relay_secret: 'relay-secret-test' }));
  assert.deepEqual(ok, { ok: true, notified: 1, failed: 0 });
  assert.deepEqual(android.pushes.map((p) => p.consumer_id), [21]);
  assert.equal(ios.pushes.length, 0);
  assert.equal((await notify.handler(android.ctxFor({ job_id: job.id, kind: 'hello', relay_secret: 'relay-secret-test' }))).error, 'BAD_INPUT');
});

test('every function refuses a missing or malformed device id', async () => {
  for (const [fn, body] of [[shop, { action: 'get' }], [jobs, { action: 'list' }], [advance, { job_id: 'job-00000001', from: 'received' }],
    [follow, { action: 'list' }]]) {
    for (const device_id of [undefined, '', 'short', 'has spaces in it']) {
      const r = await fn.handler(ios.ctxFor({ ...body, device_id }));
      assert.equal(r.error, 'BAD_INPUT');
    }
  }
});

-- BenchbellDb (spec §5). Linked to both AppAmbit apps (Benchbell - iOS, Benchbell - Android), so a shop on an
-- iPhone and a customer on an Android see the same job. Safe to run again (IF NOT EXISTS).
-- Timestamps come from the database clock, never the phone.

CREATE TABLE IF NOT EXISTS shops (
  id          TEXT PRIMARY KEY,
  name        TEXT NOT NULL,
  device_id   TEXT NOT NULL UNIQUE,
  created_at  TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS jobs (
  id               TEXT PRIMARY KEY,
  shop_id          TEXT NOT NULL REFERENCES shops(id),
  code             TEXT NOT NULL UNIQUE,
  customer_name    TEXT NOT NULL,
  item             TEXT NOT NULL,
  problem          TEXT NOT NULL,
  status           TEXT NOT NULL DEFAULT 'received',
  created_at       TEXT NOT NULL,
  started_at       TEXT,
  ready_at         TEXT,
  picked_up_at     TEXT,
  ready_notified   INTEGER NOT NULL DEFAULT 0,
  reminder_sent_at TEXT
);

CREATE TABLE IF NOT EXISTS followers (
  job_id       TEXT NOT NULL REFERENCES jobs(id),
  device_id    TEXT NOT NULL,
  platform     TEXT NOT NULL,
  consumer_id  TEXT,
  followed_at  TEXT NOT NULL,
  PRIMARY KEY (job_id, device_id)
);

CREATE INDEX IF NOT EXISTS idx_jobs_shop ON jobs(shop_id, status);
CREATE INDEX IF NOT EXISTS idx_followers_device ON followers(device_id);

# Benchbell · Cloud Code

Six AppAmbit Cloud Code functions behind the app. They are deployed **the same way to both AppAmbit apps**
(**Benchbell - iOS** and **Benchbell - Android**), and both apps are linked to one database, **BenchbellDb**.
Because of that, a shop on an iPhone and a customer on an Android phone see the same job.

| Function | Trigger | What it does |
|---|---|---|
| `shop` | HTTP `shop` | Create this phone's shop (once; again = same shop) or read it. |
| `jobs` | HTTP `jobs` | Create a job (the code is drawn in the cloud), list the shop's jobs with counts (runs the reminder check first), or read one. Only the shop's own phone. |
| `advance` | HTTP `advance` | One tap = one step forward, with ONE conditional `UPDATE … WHERE status = <from>`. Turning Ready pushes every follower, once. |
| `follow` | HTTP `follow` | The customer: peek at a job by code, follow it (saves the push address), list the followed jobs (runs the reminder check first). |
| `check_reminders` | HTTP `check_reminders` + Schedule daily 09:00 UTC (iOS app) | One reminder per job still Ready after `REMINDER_MINUTES`, claimed with one conditional `UPDATE`. |
| `notify` | HTTP `notify` | The relay: pushes the followers on *this* app's platform. Needs `RELAY_SECRET`. Phones never call it. |

## Files

- `_shared.mjs` holds the helpers every function needs. `parts/<name>.mjs` holds each handler.
- `node cloud_functions/make.mjs` writes the six deployable files (`shop.mjs` …). Cloud Code takes one file per
  function, so **edit `_shared.mjs` or `parts/`, never the generated files**.
- `schema.sql` is the BenchbellDb schema. It is safe to run again (`IF NOT EXISTS`).
- `node --test cloud_functions/*.test.mjs` runs the tests against an in-memory SQLite with the same schema and two
  fake AppAmbit apps that share it. The relay is a fake `fetch` that runs the other app's `notify`.

## Set up

1. Create **BenchbellDb**, link it to both apps, and run `schema.sql`.
2. Create the six functions in **each** app. Timeout 15 s for `shop`, 30 s for the others (they can push). Deploy each
   generated file, activate it, and add an HTTP trigger whose slug is the function name.
3. Environment on every function in each app:

   | Key | Where | Value |
   |---|---|---|
   | `PLATFORM` | all six | `ios` in the iOS app, `android` in the Android app |
   | `REMINDER_MINUTES` | all six | minutes Ready before the reminder (spec: 4320 = 3 days; the device test uses 2) |
   | `OTHER_APP_KEY` (secret) | all but `shop` | the App Key of the **other** platform's app |
   | `RELAY_SECRET` (secret) | all but `shop` | one long random value, the same in both apps |

   Never paste an App Key or `RELAY_SECRET` in chat, code, a log or a committed file.
4. Add the `check_reminders` schedule (daily) in one app.

## Push across platforms

`ctx.appambit.push` only reaches phones of the app the function runs in. The function that pushes sends its own
platform directly; for the other platform it gets a consumer token from the other app and calls that app's
`notify` with `RELAY_SECRET` (the Handbaton relay). Each push has 10 s and the relay 12 s, so a slow push counts as
failed instead of holding the shop's tap.

## What we checked on AppAmbit (2026-12-02)

- **One database round trip per call.** Every handler batches its statements (`ctx.appambit.batch`): the list
  calls the phones make every 5 s are one trip; `advance` is the update + the job + its followers in one trip.
- **A repeated create is safe.** `jobs create` sent twice with the same `job_id` returned the same job and code.
- **A repeated step is safe.** `advance` from `received` sent twice: the second answered the job as it is now
  (`moved: false`).
- **The schedule trigger did not fire.** A test function on a 5-minute schedule kept `last_run_at: null` and
  `next_run_at: 16:55` for 20 minutes (four missed slots); its trigger was then removed. The reminder therefore
  also runs from the lazy check in `jobs list` and `follow list` (spec §4.1). On the emulators the shop's 5 s
  poll claimed it 2 min 3 s after Ready, and it reached the Android phone.
- **Real push, both directions of the relay.** Shop on the iOS simulator, customer on the Android emulator:
  `advance` (iOS app) → `notify` (Android app) answered `notified: 1` in 559 ms and the notification showed on the
  phone. Tapping it opened My repairs with that job.
- **A push can count as failed and still arrive.** The reminder's `notify` answered `failed: 1` ("push failed
  timeout", 10.3 s), yet the reminder showed on the phone. AppAmbit sometimes answers the push call after our
  10 s limit. So `failed` means "not confirmed", not "not delivered".

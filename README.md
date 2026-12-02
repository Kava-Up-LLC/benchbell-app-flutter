<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://assets.appambit.com/logo-dark.svg">
  <source media="(prefers-color-scheme: light)" srcset="https://assets.appambit.com/logo-light.svg">
  <img src="https://assets.appambit.com/logo-light.svg" alt="AppAmbit" width="280">
</picture>

<br><br>

<img src="assets/branding/icon.png" alt="Benchbell icon" width="96">

# Benchbell — "It's ready" without the phone calls (Flutter)

**A repair shop logs each job and hands the customer a ticket with a code. The shop moves the job Received → In
progress → Ready → Picked up with one tap, and the customer's phone buzzes the moment it's ready — plus one reminder
if it isn't picked up. Database, Cloud Code, Push and Analytics on [AppAmbit](https://appambit.com) — no server of
your own, no login.**

App **07 / 07** of the *7 apps in 7 days* series — built with **one prompt**.

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.11-0175C2?logo=dart&logoColor=white)
![Backend](https://img.shields.io/badge/backend-AppAmbit%20Cloud%20Code-16A085)
![Push](https://img.shields.io/badge/push-AppAmbit-8E44AD)
![Tests](https://img.shields.io/badge/tests-21%20app%20%2B%2019%20cloud-27AE60)

[![Facebook](https://img.shields.io/badge/Facebook-AppAmbit-1877F2?logo=facebook&logoColor=white)](https://www.facebook.com/profile.php?id=61583377906035)
[![Instagram](https://img.shields.io/badge/Instagram-@appambit-E4405F?logo=instagram&logoColor=white)](https://www.instagram.com/appambit/)
[![YouTube](https://img.shields.io/badge/YouTube-@AppAmbit-FF0000?logo=youtube&logoColor=white)](https://www.youtube.com/@AppAmbit)

</div>

---

## Contents

- [What this is](#what-this-is)
- [Built with one prompt](#built-with-one-prompt)
- [Quick start](#quick-start)
- [Backend setup (AppAmbit)](#backend-setup-appambit)
- [How AppAmbit drives the app](#how-appambit-drives-the-app)
- [How it is put together](#how-it-is-put-together)
- [What's included](#whats-included)
- [Make it yours](#make-it-yours)
- [Checks](#checks)
- [Troubleshooting](#troubleshooting)
- [What the agent did](#what-the-agent-did)
- [Learn more](#learn-more)
- [Follow AppAmbit](#follow-appambit)

## What this is

A customer drops off a broken phone and then calls the shop every other day: "Is it ready yet?" **Benchbell** turns
that call into a notification:

- **One phone is the shop.** Name it once ("Fix-It Corner") — no accounts, the phone identifies itself.
- **A new job is a ticket in seconds:** customer, item and problem → a 6-character code like `R7Q 4K2` and a QR.
  Share it or show it.
- **One tap per step:** Start work · Mark ready · Picked up. Filter chips with counts show where every job is.
- **The customer follows the job** from their own phone by typing the code (case and spaces don't matter). They see
  the shop, the item and every step with its time — never another customer's name.
- **Mark ready → "Your iPhone 13 is ready for pickup at Fix-It Corner."** On iPhone and Android. Tapping it opens
  the raspberry "Ready for pickup" card.
- **One reminder** if it's still not picked up after `REMINDER_MINUTES` (3 days in the spec).
- **Online only:** lists refresh every 5 seconds; a failure shows "No connection" with Retry.

<div align="center">

| Jobs (shop) | Job detail (shop) | My repairs (customer) |
|:---:|:---:|:---:|
| <img src="design/captures/jobs.png" alt="Jobs" width="230" /> | <img src="design/captures/detail.png" alt="Job detail" width="230" /> | <img src="design/captures/my_repairs.png" alt="My repairs" width="230" /> |
| *Every job, one tap to the next step.* | *Steps with times, who follows it.* | *The customer's view, no calls.* |

</div>

> Real captures: the shop on the iOS simulator, the customer on the Android emulator. Design: **"Claim ticket"** —
> the job is a paper repair ticket and Ready rings the shop's service bell. All approved screens in
> [`design/screens/`](design/screens/), the rules in [DESIGN.md](DESIGN.md).

## Built with one prompt

The whole app — backend, app, push, tests and a real run on two devices — was built with **one prompt** sent to a
coding agent (Claude Code) with the **AppAmbit MCP** connected. It's in **[`prompts.md`](prompts.md)**, ready to paste:

| Step | Where | What it builds |
|---|---|---|
| 0 | By hand | The AppAmbit apps and their keys in `.env`, Firebase `google-services.json`, push credentials |
| 1 | Agent + AppAmbit MCP + Flutter | Everything: backend, the app, push, tests, the real test on two devices |

## Quick start

**Prerequisites:** Flutter with Dart `^3.11`, Xcode and/or Android Studio, an
[AppAmbit account](https://appambit.com) with **Database**, **Cloud Code** and **Push** enabled, and a Firebase
project (Android push only).

```bash
git clone <your fork> benchbell && cd benchbell
cp .env.example .env     # fill in both App Keys
flutter pub get
flutter run
```

`.env` (git-ignored, never commit it):

```
APPAMBIT_IOS_APP_KEY=<your iOS app key>
APPAMBIT_ANDROID_APP_KEY=<your Android app key>
```

Branches: `main` = the Flutter scaffold, untouched · `develop` = all the work.

### Push credentials (by hand, once)

- **Android:** in Firebase add an Android app with your package, download `google-services.json` to `android/app/`
  (git-ignored) and upload the service account JSON to your Android app in AppAmbit. See AppAmbit's
  [FCM requirements](https://docs.appambit.com/push-notifications/fcm-requirements/).
- **iOS:** create an App ID with **Push Notifications** for your bundle id, and an APNs key (**Sandbox &
  Production**). Upload the `.p8` to your iOS app in AppAmbit with its Key ID, Team ID and bundle id.

## Backend setup (AppAmbit)

Paste the prompt in [`prompts.md`](prompts.md) with the AppAmbit MCP connected and the agent creates all of this.

### Database — `BenchbellDb`

Linked to **both** apps, so a shop on an iPhone and a customer on an Android phone see the same job. Run
[`cloud_functions/schema.sql`](cloud_functions/schema.sql) once: 3 tables (`shops`, `jobs`, `followers`) and 2
indexes. It is safe to run again (`IF NOT EXISTS`).

### Cloud Code

Six functions, deployed **the same way to both apps**, each with an HTTP trigger whose slug is its name. Full contract
and set-up steps in **[cloud_functions/README.md](cloud_functions/README.md)**.

| Function | Does |
|---|---|
| `shop` | Create this phone's shop (once; again = the same shop) or read it |
| `jobs` | Create a job (the code is drawn in the cloud), list the shop's jobs with counts (runs the reminder check first), read one |
| `advance` | One tap = one step forward, with one conditional `UPDATE`. Turning Ready pushes every follower, once |
| `follow` | The customer: look a job up by code, follow it, list the followed jobs (runs the reminder check first) |
| `check_reminders` | One reminder per job still Ready after `REMINDER_MINUTES`, claimed with one conditional `UPDATE` |
| `notify` | The relay that pushes the other platform's phones. Needs `RELAY_SECRET`; phones never call it |

- **Push across platforms.** `ctx.appambit.push` only reaches phones of the app the function runs in. So the
  function pushes its own platform directly, and calls the other app's `notify` with `RELAY_SECRET` for the rest.
- **Env per function:** `PLATFORM` (`ios` / `android`), `REMINDER_MINUTES` (spec: 4320), and the secrets
  `OTHER_APP_KEY` and `RELAY_SECRET` on every function except `shop`.
- **Lazy reminder check.** `check_reminders` also has a daily schedule, but `jobs list` and `follow list` run the
  same check first, so the reminder goes out even when the schedule doesn't fire.
- `_shared.mjs` + `parts/<name>.mjs` are the source; run `node cloud_functions/make.mjs` to build the six deployable
  files. Never edit the generated files by hand.

## How AppAmbit drives the app

```
Shop (iPhone)    ──► jobs create ─► jobs (code R7Q4K2)  ──► ticket: code + QR

Maria (Android)  ──► follow add ──► followers (push address, platform)

Shop             ──► advance in_progress → ready ─► ready_at, ready_notified (once)
                                                    ├─► push iOS followers
                                                    └─► notify (Android app) ─► push Android followers
                                                        "Your iPhone 13 is ready for pickup at Fix-It Corner."

Still Ready after REMINDER_MINUTES
                 ──► jobs list / follow list / check_reminders ─► 🔔 once
                     "Reminder: your iPhone 13 is still waiting for you at Fix-It Corner."
```

## How it is put together

```
lib/
├── main.dart            dotenv → AppAmbit SDK → push → runApp
├── app.dart             Start, the shop (Jobs + "+" under the floating tab bar) or the customer (My repairs)
├── core/                theme tokens, the job code and statuses, times, the 5-second poller, shared widgets,
│   └── appambit/        …and the only place that touches the AppAmbit SDK (cloud, push, analytics, diagnostics)
└── features/            start · shop · customer
                         views → controllers (ChangeNotifier) → repositories → core/appambit
```

No state-management package: controllers extend `ChangeNotifier` and views rebuild with `ListenableBuilder`. The job
rules (the code, the steps, a draft, the snackbar after a step) are plain Dart and tested without widgets.

Things that came out of running it on the iOS simulator and the Android emulator:

- **A step repeated after a timeout is safe.** `advance` moves the job only `WHERE status = <from>`; the call that
  wins answers `moved: true` and pushes, any other one gets the job as it is now (`moved: false`) and nothing is sent
  twice. Two Mark ready at once → one push round.
- **A Create ticket repeated after a timeout is safe.** The phone sends its own `job_id`, so a second Create returns
  the same job and code.
- **One database round trip per call.** Every function reads and writes in one `ctx.appambit.batch`; quick calls are
  sent once more after a 10 s timeout, a step waits 40 s for its pushes and is never resent.
- **A notification opens the job.** Tapping it opens My repairs with that job on top.

## What's included

| Area | Where |
|---|---|
| Start, name the shop | `lib/features/start/` |
| Jobs with filter chips and counts, one-tap steps, New job, the ticket (code + QR, Share), job detail | `lib/features/shop/` |
| Follow a repair by code, My repairs with the stepper and the Ready card | `lib/features/customer/` |
| AppAmbit Cloud Code, Push, Analytics and diagnostics (long-press the shop name for a test crash) | `lib/core/appambit/` |
| "Claim ticket" theme and shared widgets | `lib/core/theme/`, `lib/core/widgets/` |
| Bricolage Grotesque (OFL) and the app icon | `assets/` |
| Cloud Code sources, schema and tests | `cloud_functions/` |

## Make it yours

- **App keys** — your own, in `.env`.
- **Reminder time** — `REMINDER_MINUTES` on the functions (4320 = 3 days in the spec; the demo used 2).
- **App name** — `ios/Runner/Info.plist` (`CFBundleDisplayName`) and `android/app/src/main/AndroidManifest.xml`
  (`android:label`).
- **Bundle id / applicationId** — `com.kavaup.benchbell` (change it with `dart run change_app_package_name:main
  <new.id>`). It must match your Firebase app and your APNs App ID.
- **Icon** — replace `assets/branding/icon.png` and `icon_foreground.png`, then run `dart run flutter_launcher_icons`.

## Checks

```bash
flutter analyze                                  # no issues
flutter test                                     # 21 unit and controller tests
node --test cloud_functions/benchbell.test.mjs   # 19 cloud tests against in-memory SQLite
```

The cloud tests run two fake AppAmbit apps that share one database, so they cover the relay, two Mark ready at the
same time (one push round), the reminder sent once and never after Picked up.

## Troubleshooting

| Symptom | Fix |
|---|---|
| Only one platform gets the push | The six functions must be in **both** apps, each with its own `PLATFORM`, and `OTHER_APP_KEY` / `RELAY_SECRET` set. |
| No push on iOS | The bundle id needs an App ID with Push, and the APNs key must be **Sandbox & Production**. Relaunch the app after fixing it so it registers again. |
| No push on Android after a force stop | Android doesn't deliver to a force-stopped app until it's opened again. |
| The reminder never comes | The schedule may not fire; the check also runs on every `jobs list` and `follow list`, so it comes on the next refresh of either phone. |
| "The notification couldn't be sent" but it arrived | AppAmbit sometimes answers the push call after the 10 s limit; `failed` means "not confirmed". |
| "No connection" now and then | Two database calls at the same time can stall in AppAmbit; see [cloud_functions/README.md](cloud_functions/README.md). Retry works. |
| `flutter build ios --simulator` fails on Xcode 27 ("does not contain architectures") | Run `flutter run -d <simulator>` instead; it builds only the simulator's own architecture. |

## What the agent did

| AppAmbit | Benchbell app |
|---|---|
| 1 database (`BenchbellDb`) linked to 2 apps: 3 tables, 2 indexes | 14 approved screens built in Flutter, iOS and Android |
| 6 Cloud Code functions × 2 apps, 12 HTTP triggers, 1 schedule | Shop: name, jobs with chips, new job + ticket, one-tap steps, detail |
| Env and secrets set through the MCP, never printed | Customer: follow by code, My repairs, the Ready card |
| Cross-platform push relay (`notify`) | Push: Ready and reminder, tap opens the job |
| 19 cloud tests on in-memory SQLite | 21 tests, analytics events, test crash, "No connection" with Retry, real run on the iOS simulator + Android emulator |

## Learn more

- [prompts.md](prompts.md) — the one prompt the app was built with
- [cloud_functions/README.md](cloud_functions/README.md) — every function's contract and what the real test showed
- [DESIGN.md](DESIGN.md) · [design/screens/](design/screens/) — the look
- [AGENTS.md](AGENTS.md) — rules for coding agents
- [AppAmbit](https://appambit.com) · [AppAmbit docs](https://docs.appambit.com) · [Flutter docs](https://docs.flutter.dev)

## Follow AppAmbit

New apps every week, built on AppAmbit with an AI agent:

- **Facebook** — [facebook.com/AppAmbit](https://www.facebook.com/profile.php?id=61583377906035)
- **Instagram** — [@appambit](https://www.instagram.com/appambit/)
- **YouTube** — [@AppAmbit](https://www.youtube.com/@AppAmbit)

---

<div align="center"><sub>Built with Flutter + AppAmbit. One prompt, a real app with a backend.</sub></div>

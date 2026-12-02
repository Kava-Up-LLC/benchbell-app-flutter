# The prompt behind Benchbell

Benchbell is "it's ready" without the phone calls. The shop logs a repair and hands over a ticket with a code; the
customer follows it from their phone and gets a notification the moment it's ready.

> *As the owner of a repair shop, I want to mark a job as ready and have the customer notified automatically; and as
> the customer, I want to check my job's status without calling.*

The app is built with **one prompt** sent to a coding agent (Claude Code) with the **AppAmbit MCP** connected.

| Step | Where | What it builds |
|---|---|---|
| 0 | By hand | The AppAmbit apps and their keys in `.env`, `google-services.json`, push credentials |
| 1 | Agent + AppAmbit MCP + Flutter | Everything: backend, the app, push, tests, the real test on two phones |

---

## 0. By hand

1. AppAmbit: **Benchbell - App - iOS** and **Benchbell - App - Android**. Both App Keys are in `.env` (git-ignored). ✅
2. Firebase: Android app `com.kavaup.benchbell`; `android/app/google-services.json` is in place (git-ignored). ✅
   Service account uploaded to **Benchbell - App - Android**. ☐
3. iOS push: APNs `.p8` (same team key as the other apps) + Key ID + Team ID uploaded to **Benchbell - App - iOS**
   (Sandbox & Production), bundle id `com.kavaup.benchbell`. ☐

Record the terminal while the prompt is pasted (1 s still before, paste, Enter, 5 s after). It goes in the video.

---

## 1. The prompt

```text
Build Benchbell, a repair-shop ticket app for iPhone and Android, on AppAmbit, from start to finish.
Use the AppAmbit MCP (call get-started-tool first) with the apps "Benchbell - App - iOS" and
"Benchbell - App - Android". Follow AGENTS.md, docs/tech/benchbell/tech_benchbell.md,
docs/tech/benchbell/hus_benchbell.md, DESIGN.md and the screens in design/screens/ (open them).

The idea: a repair shop logs a job (Maria, iPhone 13, broken screen) and hands the customer a
ticket with a code and a QR. The shop moves it Received → In progress → Ready → Picked up with one
tap. The customer follows it from their own phone with the code or the QR, no account. When the
shop taps Ready, the customer's phone gets "Your iPhone 13 is ready for pickup". If it's not
picked up after 3 days, one reminder. No login.

1. SET UP THE APP
- Change the app id to com.kavaup.benchbell on both platforms with the change_app_package_name
  package (dev dependency), display name Benchbell, Android minSdk 24. Keys are already in .env,
  google-services.json is already in android/app.
- App icon from assets/branding with flutter_launcher_icons (adaptive background #FBE4EE).

2. THE BACKEND (AppAmbit)
- Read ../handbaton_app/cloud_functions/README.md first: same relay, same lessons.
- First check a schedule trigger fires (tiny test function every few minutes). If it doesn't,
  tell me and keep going with the lazy check (spec §4.1); don't invent another workaround.
- BenchbellDb linked to BOTH apps: shops, jobs, followers (spec §5).
- Cloud Code on both apps, HTTP trigger with the same name: shop, jobs, advance, follow,
  check_reminders, notify; check_reminders also on a daily schedule. Moving a status and the
  reminder are ONE conditional update each. Pushes go to both platforms with the relay. One
  database round trip per call. Env & secrets per spec §4: set them with the MCP if you can
  (never print a key); if not, list them at the end and keep going. REMINDER_MINUTES = 2 for now.
- Unit tests against a real in-memory SQLite, including two "Ready" taps at the same time (one
  push round, not two) and the reminder sent once. Then run it for real with test devices and
  delete the test data.

3. THE APP (Flutter)
- No state-management packages: ChangeNotifier controllers + ListenableBuilder, no setState for
  app data. Every AppAmbit call in lib/core/appambit/. Rules in plain Dart, tested.
- Theme tokens from DESIGN.md in lib/core/theme/. Bricolage Grotesque is already in assets/fonts.
- Start → I'm a shop (shop name) or I'm a customer. Shop: Jobs with status chips and the one-tap
  next step (Start work, Mark ready, Picked up), + New job → the ticket with code and QR (qr_flutter,
  Share), job detail. Customer: My repairs with the status stepper and the raspberry "Ready for
  pickup" card, Follow a repair with 6 code boxes or Scan the QR (mobile_scanner). Every screen
  matching its PNG. Lists refresh every 5 seconds.
- Long-press the shop name calls AppAmbitSdk.generateTestCrash (for the crash demo).
- No internet: "No connection" banner with Retry on every screen. Analytics events from spec §8.

4. PUSH
- appambit_sdk_push_notifications started after the core SDK. Android: Firebase BoM messaging,
  google-services plugin, POST_NOTIFICATIONS, setNotificationsEnabled(true). iOS: Push
  capability, remote-notification background mode, APS_ENVIRONMENT per build config.
- Ask once, right after the customer follows their first repair. Tapping a notification opens My
  repairs with that job on top.

5. PROVE IT
- flutter analyze clean, flutter test and node --test green.
- Real test on a real iPhone and a real Android phone: the iPhone is the shop (Fix-It Corner),
  creates Maria's iPhone 13 job; the Android is the customer, follows it with the code. The shop
  taps Start work, then Mark ready: the Android buzzes with "Your iPhone 13 is ready for pickup"
  and shows the Ready card. Wait 2 minutes without Picked up: the reminder arrives once. Then the
  other way round (Android shop, iPhone customer, follow by QR). Trigger the test crash on each
  phone and check it shows up in Diagnostics.

End with a table "What the agent did": AppAmbit | Benchbell app, with counts. Commit on dev.
```

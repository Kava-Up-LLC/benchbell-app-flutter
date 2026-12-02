# Benchbell

"It's ready" without the phone calls. A repair shop logs each job and gives the customer a ticket with a code and a QR.
The shop moves the job Received → In progress → **Ready** → Picked up, and the customer's phone buzzes the moment it's
ready — plus one reminder if it isn't picked up in 3 days. No accounts.

Flutter (iOS + Android) on **AppAmbit** — Database, Cloud Code, Push, Analytics and crash reports. App 07 of the
"7 apps in 7 days" series.

| File | What |
|---|---|
| `AGENTS.md` | Rules for coding agents |
| `DESIGN.md` · `design/screens/` | The look and the 14 approved screens |
| `prompts.md` | The one prompt the app is built with |
| `assets/` | Bricolage Grotesque (OFL) and the app icon |
| `docs/tech/benchbell/` | Tech spec and user stories (local, not versioned) |

## Setup

1. `.env` holds both AppAmbit App Keys (git-ignored; template `.env.example`).
2. `android/app/google-services.json` is in place (git-ignored).
3. `flutter pub get` · `flutter run`

Branches: `main` = the Flutter scaffold, untouched · `develop` = all the work.

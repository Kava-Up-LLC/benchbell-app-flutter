# AGENTS.md — benchbell_app (Benchbell)

Guide for any coding agent (Claude Code, Codex, Cursor…) working in this repo. Read it first.
Behavioral guidelines in the parent `../CLAUDE.md` (apps_cms) apply here too: think first, keep it simple,
touch only what you must, verify.

## What this is

Benchbell — "It's ready" without the phone calls. A repair shop logs each job and hands the customer a ticket with a
code and a QR; the shop moves the job Received → In progress → Ready → Picked up; the customer follows it from their own
phone and gets "Your iPhone 13 is ready for pickup" the moment the shop taps Ready, plus one reminder after 3 days.
A Flutter app (iOS + Android) on AppAmbit: Database, Cloud Code (HTTP + schedule), Push, Analytics and crash reports.
App 07 — the last — of the "7 apps in 7 days" series.

## Source of truth

| File | Defines |
|---|---|
| **`docs/tech/benchbell/tech_benchbell.md`** | Everything: scope (6 features, nothing more), rules, data model, the cloud functions, push across two apps, the reminder check, what Handbaton taught us, folder structure, how state works, screens, acceptance criteria, risks. |
| `docs/tech/benchbell/hus_benchbell.md` | The user stories with Given/When/Then acceptance criteria. |
| `DESIGN.md` + `design/screens/*.png` | The look: tokens, components and the 14 approved screens. Open the PNGs before building a screen. |
| `prompts.md` | The one prompt the app is built with. |

Build only what the spec describes. If something is missing or unclear, ask — don't invent features.

## Hard rules

1. **No state-management packages** (`provider`, `riverpod`, `bloc`, `get_it`, `mobx`…). Controllers extend
   `ChangeNotifier`; views use `ListenableBuilder`. **No `setState` for app data** (spec §7.2).
2. **No other packages** than the ones in spec §3 without asking.
3. All AppAmbit SDK calls (core and push) live in `lib/core/appambit/`. Views never touch the SDK.
4. **The phone never writes to the database.** Everything goes through Cloud Code with the `device_id`; only the shop's
   own device creates and moves its jobs.
5. **Moving a status** and **the reminder** are one conditional `UPDATE` each (spec §6). Never check-then-write from the
   phone. A repeated tap or a retry never notifies twice.
6. **Push across two apps** uses the relay (spec §4.1, copied from `../handbaton_app`). Phones never call `notify`.
7. **One database round trip per Cloud Code call**, safe retries, no stacked reloads (AppAmbit stalls on concurrent
   database calls — spec §4.1).
8. Online only: no cache, no queue, no sync-later. Network failure → "No connection" banner + Retry.
9. Screens in English. No login, no accounts. No payments, quotes, chat or branches (out of scope).
10. **Never print, paste, log or commit** App Keys, `.env`, `google-services.json`, the Firebase service account, the
    APNs `.p8` or `RELAY_SECRET`. `.env` is already filled; read it only through `flutter_dotenv` (or, to set Cloud Code
    secrets with the MCP, read the value without echoing it).
11. Work on branch **`develop`**. Never commit to `main`. Commit at the end of each part of the prompt, clear messages.
    `docs/` is local only (git-ignored) — never force-add it.
12. In UI copy, comments for the video and summaries, don't say "server" — say "AppAmbit" or "the cloud".
13. Design: match `DESIGN.md` and `design/screens/`. Tokens live in `lib/core/theme/`, never hard-coded in views.
    Bricolage Grotesque and the app icon are already in `assets/`; don't download others.
14. App id: change it with `change_app_package_name`; icons with `flutter_launcher_icons` — not by hand.
15. Test crash: long-press the shop name on the Jobs tab → `AppAmbitSdk.generateTestCrash()` (spec §10).

## Commands

```bash
flutter pub get
flutter analyze
flutter test
node --test cloud_functions/*.test.mjs
flutter run -d <device>          # flutter devices
flutter build apk --debug
flutter build ios --debug --no-codesign
```

## Reference code (read, don't copy blindly)

- `../handbaton_app/cloud_functions/` — **the closest app**: the push relay between the iOS and the Android app
  (`notify`, `OTHER_APP_KEY`, `RELAY_SECRET`), the lazy check when schedules don't fire, `_shared.mjs` + `parts/` +
  `make.mjs`, `fake_ctx.mjs` with two fake apps, one round trip per call, `rows_written > 0`. Its README has the
  real-device findings.
- `../handbaton_app/lib/core/appambit/` and `lib/main.dart` — SDK start with per-platform keys, push start and
  permission, opening the right screen from a notification, safe retries, test crash.

Take the SDK knowledge and the patterns, not their features.

## At the end

End with a short table: **What the agent did** — one column for **AppAmbit**, one for **the Benchbell app** — in plain
words, with counts (tables, functions, screens, tests, pushes). It goes on screen in the video.

## Documento activo

- Documento: `docs/tech/benchbell/tech_benchbell.md` (HUs y board en `docs/tech/benchbell/hus_benchbell.md`)
- Objetivo: Benchbell, el taller marca Ready y el cliente recibe el aviso sin llamar.
- Fase actual: Fase 3 — Ejecución de HUs (todas en `💻 In progress`, esperando validación del usuario).

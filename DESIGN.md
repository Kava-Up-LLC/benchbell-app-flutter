# DESIGN.md — Benchbell · "Claim ticket"

The look of Benchbell. Approved on 2026-12-02. Match it; don't redesign it.

- **Screens to copy:** `design/screens/*.png` (390×844 pt, rendered at 2x). They are the source of truth for layout.
  If this file and a screen disagree, the screen wins — and say so.
- **Live canvas:** https://claude.ai/artifact/5kB4uxYgUYhi1wqqyj45fP
- **App icon:** `assets/branding/icon.png` (iOS + Android legacy) and `assets/branding/icon_foreground.png` (Android
  adaptive foreground, background `#FBE4EE`). Logo 2 "Banco y timbre": a workbench with a service bell on it.
- Sample data in the screens (Fix-It Corner, Maria, iPhone 13, R7Q 4K2…) is only for the mockups.

## 1. Idea

At a repair shop you get a paper claim ticket. Benchbell is that ticket: a white card with a perforated stub, the code
and a QR. Every job wears a **status chip**, and only one status is loud: **Ready** in raspberry — the moment the
customer's phone buzzes. Everything else stays quiet: white cards on a light lilac-grey background, a floating pill tab
bar, a deep plum for the active tab and the snackbar. No green, no black, no navy.

## 2. Color

| Token | Hex | Use |
|---|---|---|
| `bg` | `#F2F1F5` | Screen background. |
| `surface` | `#FFFFFF` | Cards, tickets, inputs, tab bar, round buttons. |
| `ink` | `#1C1720` | Main text; outline buttons ("I'm a customer", Start work, Picked up); focused input border. |
| `muted` | `#5E5866` | Secondary text, inactive icons. |
| `line` | `#E0DDE6` | Dividers, ticket perforation, outlines of unselected chips. |
| `primary` | `#C2185B` | **Primary actions and Ready**: main buttons, `+`, **Mark ready**, the Ready chip and card. White on it 5.6:1. |
| `primaryDeep` | `#9E1249` | Raspberry text on tint (hints). |
| `primaryTint` | `#FBE4EE` | Hint boxes, icon circles, the app icon background. |
| `plum` | `#3A1530` | Active tab pill, snackbar, selected filter chip, stepper done dots, Picked up button, Retry. |
| `received` / `receivedTint` | `#5F6675` / `#ECEDF1` | "Received" chip. |
| `progress` / `progressTint` / `progressDot` | `#8A5A00` / `#FCF0D6` / `#E3A32B` | "In progress" chip. |
| `picked` / `pickedTint` | `#6F6A78` / `#EFEDF2` | "Picked up" chip. |

One shadow for cards and floating things: `0 6 20 rgba(28,23,32,0.07)`.

## 3. Type

**Bricolage Grotesque**, bundled in `assets/fonts/` (Regular 400, Medium 500, SemiBold 600, Bold 700, ExtraBold 800;
OFL, `assets/fonts/OFL.txt`). Tabular figures for codes and times.

| Style | Size / weight | Where |
|---|---|---|
| `display` | 33 / 800, -0.6 letter spacing, 1.08 | Start title. |
| `code` | 34 / 800, 3 letter spacing | Code on the ticket (two lines: `R7Q` / `4K2`). |
| `title` | 24–26 / 800 | Shop name, screen headings, item on detail. |
| `navTitle` | 19 / 700 | Centered title on pushed screens. |
| `body` | 16–17 / 500–700 | Item names (17/700), buttons (17/700), paragraphs (16–17/400, 1.45–1.5). |
| `small` | 13–14 / 500–700 | Codes on cards (13/700, 1 letter spacing), chips, times. |

Sentence case. No ALL CAPS (the small code on cards is letters by nature).

## 4. Shape and spacing

- Side padding **20**. Gap between cards **10**, between sections **12–22**.
- Radius: cards **20–24**, ticket **26**, inputs **18**, code boxes **14**, chips and buttons fully round.
- Ticket perforation: 2px dashed `line` with two 24px half-circle notches in `bg` at each end.
- Tap targets ≥ 44×44. Content scrolls under the floating tab bar: leave 110 of bottom padding.

## 5. Components

| Component | Spec |
|---|---|
| **Tab bar** (shop) | Floating white pill, centered (left/right 95), bottom 22 + safe area, height 68, radius 34: **Jobs** (active `plum` pill 48 high, white icon + label) · **+** (52 `primary` circle, white plus → New job). |
| **Shop header** | "Your shop" 14/600 `muted`, shop name 24/800 (long-press = test crash), right: 44 `primaryTint` rounded square with a wrench. |
| **Status chip** | 26–30 high, round, 8px dot + label: Received · In progress · **Ready** (filled `primary`, white dot and text) · Picked up. |
| **Filter chips** | "All · 6", "Received · 2"… 36 high; selected = `plum` fill, white text; row scrolls sideways. |
| **Job card** | White, radius 20, padding 14/16: code (13/700 `muted`) + status chip · item 17/700 · "Broken screen · Maria" 14 `muted` · time 13 `muted` + next-step button (40 high): **Start work** / **Picked up** = 2px `ink` outline with arrow; **Mark ready** = filled `primary` with bell. After Ready: 2px `primary` ring + line "🔔 Maria was notified · 11:42 am" (bell icon, not emoji). |
| **Ticket card** | White, radius 26: shop 14/600 `muted`, "iPhone 13 · Maria" 22/800, problem, perforation, QR 132 + "Code" + code, help line. |
| **Status stepper** | 4 rows: 28 dot (done = `plum` with check; current = filled, white center; Ready current = `primary`; future = outline `#C9C4D0`), 2px connector, label (current 800), time on the right. |
| **Ready card** (customer) | `primary` fill, radius 24, white text: 52 bell circle, "Ready for pickup" 24/800, "Since 11:42 am", "Your **iPhone 13** is ready at **Fix-It Corner**. Bring your ticket R7Q 4K2." Shadow `0 12 28 rgba(194,24,91,.25)`. |
| **Hint box** | `primaryTint`, radius 16, bell icon + 14 `primaryDeep` text ("We'll notify you when it's ready. No need to call."). |
| **Snackbar** | `plum`, radius 18, 56 high, above the tab bar: bell icon + "**Ready.** Maria got a notification." 4 seconds. |
| **Code boxes** | 6 boxes 46×58, radius 14, 3 + gap + 3. Focused box 2px `ink`. |
| **Found card** | White row: 44 `primaryTint` wrench square, "iPhone 13 · Fix-It Corner", "Found your repair", status chip. |
| **Primary button** | Full width minus 20+20, 56 high, `primary`, white 17/700, fixed at the bottom of pushed screens. |
| **Alert banner** | White card, `primaryTint` circle with wifi-off, "No connection" + "Benchbell needs internet to update jobs.", `plum` **Retry**. Skeletons below. |

Icons: the built-in `Icons.*_rounded` set: list, add, build (wrench), storefront, confirmation_number (ticket),
notifications, qr_code_scanner, ios_share, arrow_back_ios_new, arrow_forward, check, schedule, wifi_off, person.
Size 18–22.

## 6. Screens

| # | File | Screen | Key points |
|---|---|---|---|
| 1 | `01_start.png` | Start | Tilted ticket with a Ready chip and the bell badge, "It's ready. No call needed.", **I'm a shop** / **I'm a customer**. |
| 2 | `02_shop_setup.png` | Your shop | "What's your shop called?", Shop name, **Start taking jobs**. |
| 3 | `03_jobs_empty.png` | Jobs, none yet | Ticket icon, "No jobs yet", **New job**. |
| 4 | `04_new_job.png` | New job | Customer name, Item, Problem, the Mark-ready hint, **Create ticket**. |
| 5 | `05_ticket_created.png` | Ticket | The ticket card with QR and code, **Share** / **Done**. |
| 6 | `06_jobs.png` | Jobs | Filter chips, three cards with Mark ready / Start work / Picked up. |
| 7 | `07_marked_ready.png` | Marked ready | The card ringed in raspberry, "Maria was notified", the snackbar. **The key moment, shop side.** |
| 8 | `08_job_detail.png` | Job | Stepper with times, notified + reminder lines, **Picked up**. |
| 9 | `09_follow_a_repair.png` | Follow a repair | Code boxes, Found card, **Scan the QR**, **Follow this repair**. |
| 10 | `10_scan_qr.png` | Scan | Camera frame, help line, **Type the code instead**. |
| 11 | `11_my_repair_in_progress.png` | My repairs | Card with stepper at In progress, the "We'll notify you" hint, + Follow another repair. |
| 12 | `12_my_repair_ready.png` | Ready | The raspberry Ready card + stepper. **The key moment, customer side.** |
| 13 | `13_notifications.png` | Notifications | Lock screen: "Your iPhone 13 is ready for pickup…" and the reminder. System UI — reference only. |
| 14 | `14_no_connection.png` | No connection | Alert banner + skeletons. Same banner on every screen. |

## 7. Motion and feel

- **Mark ready**: the button turns into the Ready chip with a short raspberry pulse on the card ring (300 ms) and a
  light haptic; the snackbar slides up.
- On the customer's phone a job turning Ready swaps its card for the Ready card (cross-fade 200 ms).
- Lists refresh quietly (no spinner) every 5 seconds; first load uses skeletons.

## 8. Copy

Plain English, short. Buttons say what happens: "I'm a shop", "Start taking jobs", "Create ticket", "Start work",
"Mark ready", "Picked up", "Follow this repair", "Scan the QR", "Retry". Never "server" — say "AppAmbit" or "the cloud".

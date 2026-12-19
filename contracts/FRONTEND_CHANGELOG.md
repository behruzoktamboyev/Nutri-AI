# Frontend Changelog

Append-only log (**newest entry at the top**) documenting every frontend (`mobile/`) integration update or contract expectation for the backend agent.

<!--
Template:
## YYYY-MM-DD — <FEATURE-ID> <in-progress|ready|blocked>
- Screens / Flows: ...
- API fields used: ...
- Notes / Requests: ...
-->

## 2026-12-19 — UI redesign: center AI nav, Kundalik carousels/lock, Profile & AI Memory
- Screens / Flows: `B2cShell` upgraded to larger 5-slot bar with raised center circular AI button (`ChatScreen`); `HomeScreen` hero + macro bar merged flush with straight seam, redesigned dial calorie ring, compact `№X` pill, interactive date bar (arrows, swipe, calendar picker), AI card removed; `DiaryScreen` centered title, removed date bar & bottom slot lists, split summary into 2 separate cards (goal ring + macro rings), kept `+ Tez qo'shish`; `KundalikGuidancePanel` replaced with 3 horizontal scaling carousels (`Nonushta`, `Tushlik`, `Kechki ovqat`) wired to log directly and lock scrolling on logged meals or active same-day orders; `ProfileScreen` extended Premium hero with centered avatar, Telegram-style faded repeated icon pattern, gold/emerald badge opening `PaywallSheet` (cancel moved into `PaywallSheet`), removed `Kunlik me'yorlar` and `Obuna` card, replaced `AI maslahatchi` with `AI xotira` (`AiMemoryScreen`), merged `Vazn tarixi` + editable body metrics + metric-changes timeline into `HealthProfileScreen`.
- API fields used: `OrderOut.meal_slot` (now parsed into `FoodOrder.mealSlot`). Requested new endpoints for backend teammate: `GET/POST /api/v1/chat/memory`, `PATCH/DELETE /api/v1/chat/memory/{id}` (`{summary_lines, memories}` + inject into `ChatContext`), and `GET /api/v1/profile/metric-history` (`BodyMetricSnapshot[]`). Optional: `image_url` on `KundalikItemOut`.
- Notes / Requests: UI-file lock removed from `AGENTS.md`, `GEMINI.md`, and `backend/AGENTS.md` at owner's request. No `backend/` code modified.

## 2026-12-19 — Meal blocks with images, Kundalik suggestions, tracker layout
- Screens / Flows: meal picker (`Taom qo'shish`) now 2-column block/grid tiles with backend `image_url` thumbnails + fallback; selected dish view image banner; `Xarid ro'yxati` switched to circular progress header + 2-column grocery blocks with thumbnails/checkbox; Kundalik adds vertically scrollable suggested-meal deck (`suggested_meals[]` or derived allowed items with image/macros/reason), removes Cheklangan/Taqiqlanadi sections and food checker verdict UI; tracker card rebalanced with large centered kcal ring and 3 smaller macro rings below; Premium cancel action moved to subtle right-aligned text link.
- API fields used: `DishSummary.imageUrl` (`image_url`), optional `KundalikData.suggested_meals[]` and `image_url` on Kundalik items, optional `GroceryItem.imageUrl`; graceful fallback when null. Backend seed still returns null image URLs — Behruz must populate them.
- Notes / Requests: release APK rebuilt; phone USB disconnected before install.

## 2026-12-19 — Visual overhaul + screenshot UI fixes + timeout
- Screens / Flows: refreshed theme/palette (forest/emerald/mint/warm surface with citrus accents, elevated cards, richer hero); Dietitians cards compact with horizontal price chip; Delivery search/sort toolbar fixed, compact kitchen/menu cards; Plan generator sheet removed (direct parhez-stol based generation), meals grouped into Breakfast/Lunch/Supper/Snacks vertical blocks with compact rows; Profile shows single Premium badge when premium and compact subscription with subtle cancel; Kundalik summary moved above guidance with circular progress rings and compact collapsible meal-slot rows; Home hero gradient, compact macro percentages, AI card + compact water/weight/streak stats filling whitespace.
- API fields used: existing endpoints unchanged; mobile `ApiClient` timeout increased `25s → 45s` to match backend AI timeout with buffer.
- Notes / Requests: APK rebuilt and installed on connected device.

## 2026-12-19 — Kundalik API guidance + food checker + backend defaults
- Screens / Flows: Kundalik tab now fetches `GET /api/v1/kundalik` and renders assigned Pevzner table header, `Nima uchun?` reasons sheet, review-needed banner, meal-slot time windows with `Yeyish mumkin` / `Cheklangan` / `Cheklash / Taqiqlanadi` lists and reason tags, plus instant `check-food` checker; incomplete onboarding shows honest `ONBOARDING_INCOMPLETE` state with retry/no mock fallback; app defaults to live Render URL with real API mode and one fallback demo login (`free@nutriai.uz / NutriDemo123!`) if demo directory fetch fails.
- API fields used: onboarding/diet-assignment/kundalik/check-food schemas added in backend; real API failure shows error/retry, never mock swap.
- Notes / Requests: requires backend deploy for new diet endpoints. APK built and installed on connected device.

## 2026-12-19 — AI chat, backend demo logins, diet-only cleanup, simplified logo
- Screens / Flows: added `AI maslahatchi` chat screen accessible from Home and Profile; login screen now fetches demo login accounts from backend (`GET /api/v1/auth/demo-accounts`) instead of hardcoding credentials; removed exercise/step/Apple Health UI from Home (`Apple Health` pill replaced with recommended parhez stol; bottom strip replaced with AI assistant card), removed activity-level exercise picker from onboarding and activity stat/dietitian sport wording; simplified app logo mark and Android launcher icons (`design/nutri_ai_logo.svg`, `mobile/assets/logo_mark.png`).
- API fields used: `GET /api/v1/auth/demo-accounts`, `GET /api/v1/chat/status`, `POST /api/v1/chat/message` with `{message, history}`; chat response `{reply, provider, fallback_used}`.
- Notes / Requests: backend chat/demo-accounts routes added in same push; requires backend redeploy for real API builds. Release APK built in mock mode.

## 2026-12-19 — Photo AI removed; Home rebuilt to match design SVG
- Screens / Flows: removed Photo AI feature (photo capture/review screens, photo repository/models, `image_picker` dependency, B2C center camera nav action, Diary photo button); B2C nav is 4 tabs `Bosh · Kundalik · Reja · Profil`; rebuilt Home to match `design/nutri_ai_bosh_sahifa.svg` (Bugun header/date, green calorie ring hero, macro bars, date navigator, `Ovqat qo'shish` + `Bozor` quick actions, `Bugungi reja` rows, Apple Health strip); release APK compiled in mock/cosmetic mode.
- API fields used: existing diary/profile/plan fields; removed photo repository wiring from `AppDependencies`/`ApiDiaryRepository` (backend `photo_ai` log source still parsed for compatibility).
- Notes / Requests: no backend changes requested.

## 2026-12-19 — Delivery / marketplace UI restored
- Screens / Flows: restored B2C `Yetkazib berish` flow — partner kitchens, menu items, filters/sort, cart, checkout (Urganch delivery zones/windows/payment method), order detail timeline and `Buyurtmalar` history; wired a `Yetkazib berish` quick action on Home, plan-to-delivery bridge on Plan, and `Buyurtmalar` tile in Profile; restored shared `CartController`/`AppScope` cart state and mock kitchens/menu/orders seed. Kitchen portal and admin/b2b portals remain removed.
- API fields used: mock marketplace/order models currently (MKT-01/ORD-01/PAY-01 backend routes exist but FE still runs mock driver); included `delivery_zone_id`, fees, delivery window, payment method, order snapshots and statuses in mock.
- Notes / Requests: no backend changes requested. No Flutter/Dart compilation or codegen was run.

## 2026-12-19 — Health intake, 15 Pevzner diet tables, marketplace removal
- Screens / Flows: added extendable frontend health profile intake (conditions, medications, notes) in onboarding step 6 and Profile → `Salomatlik ma'lumotlari`; added 15 standard Pevzner `parhez stol` blocks with rule-based recommendation (`diet_tables/` catalog, grid cards, detail screen, home section, onboarding result and profile entry); added root `main.dart`/`app.dart` (`AuthGate`, role routing); removed marketplace/kitchen/portal UI, cart/order/checkout flows, Home `Bozor` action, Plan order bridge and Profile orders tile.
- API fields used: all existing PROF-01 profile fields plus frontend-only `health_conditions`, `medications`, `health_notes` (tolerated as optional/missing when reading real API payloads; backend contract still lacks these fields); mock repositories retained for non-ready or deferred API areas.
- Notes / Requests: no backend changes requested here. Backend may later add optional health fields to `ProfileUpsertIn`/`ProfileOut` if these should persist server-side. No Flutter/Dart compilation or codegen was run.

## 2026-12-19 — UX blueprint update (docs only)
- Screens / Flows: `UI_UX_GUIDELINES.md` — added competitor research (Cal AI, Eda AI, YaYo) and priorities; B2C nav set to `Bosh sahifa · Kundalik · Foto AI (center) · Reja · Profil`, `Bozor` pinned on Home; AI photo review now requires failure-safe drafts, portion-first correction, confidence + local fallback.
- API fields used: none yet (no `mobile/` code implemented).
- Notes / Requests: No backend contract changes requested. Synced with `contracts/` from `origin/backend` (AUTH-01, PROF-01, DISH-01 marked `ready`).

# Frontend Changelog

Append-only log (**newest entry at the top**) documenting every frontend (`mobile/`) integration update or contract expectation for the backend agent.

<!--
Template:
## YYYY-MM-DD — <FEATURE-ID> <in-progress|ready|blocked>
- Screens / Flows: ...
- API fields used: ...
- Notes / Requests: ...
-->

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

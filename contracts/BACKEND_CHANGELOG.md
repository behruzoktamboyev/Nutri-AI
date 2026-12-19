# Backend Changelog

Append-only log (**newest entry at the top**) documenting every API change for the Flutter frontend agent.

## 2026-12-19 — SUB-01 ready
- Endpoint(s): `GET /api/v1/subscriptions/plans`, `GET /api/v1/subscriptions/me`, `POST /api/v1/subscriptions/upgrade`, `POST /api/v1/subscriptions/cancel`, `GET /api/v1/subscriptions/billing-history`
- Key changes: Free vs Premium (`39 000 so'm/oy` from `platform_settings`) plans, 7-day trial & promo-code (`URGANCH30`, `XUSH50`, `PILOT7`) upgrade via `PaymentProvider`, immediate live DB `subscription_tier` unlock for `PLAN-01` & `PHOTO-01` even with existing JWT, cancellation, and integer UZS billing history.
- Auth / Errors: `Public` (`/plans`), `Authenticated`; `401 UNAUTHORIZED`, `404 NOT_FOUND`, `422 VALIDATION_ERROR`
- BREAKING: None

## 2026-12-19 — PAY-01 & ORD-01 ready
- Endpoint(s): `GET/POST/DELETE /api/v1/cart*`, `PATCH/DELETE /api/v1/cart/items/{cart_item_id}`, `POST /api/v1/orders/checkout`, `GET /api/v1/orders`, `GET /api/v1/orders/{order_id}`, `PATCH /api/v1/orders/{order_id}/status`, `POST /api/v1/orders/{order_id}/demo-advance`, `POST /api/v1/orders/{order_id}/review`, `GET /api/v1/payments/methods`, `GET /api/v1/payments/{transaction_id}`, `POST /api/v1/payments/{transaction_id}/confirm`
- Key changes: Uzbekistan payment methods (`payme`, `click`, `uzum`, `cash_on_delivery`) with local mock checkout; immutable checkout snapshots (`subtotal_uzs`, `delivery_fee_uzs`, `total_uzs`, `commission_rate_bps`, `commission_uzs`, `kitchen_payout_uzs`, item `weight_g`/macros/`unit_price_uzs`); stock decrement; full lifecycle with timestamps & idempotent `auto_log_delivered_order` into `food_logs` on `delivered`; post-delivery rating + `portion_accurate` review; seeded sample orders in `delivered` & `preparing`.
- Auth / Errors: `Authenticated` (orders/cart/payments), `Kitchen`/`Admin` (lifecycle `/status`); `401 UNAUTHORIZED`, `403 FORBIDDEN_ROLE`, `404 NOT_FOUND`, `409 CONFLICT`, `422 VALIDATION_ERROR`
- BREAKING: None

## 2026-12-19 — MKT-01 ready
- Endpoint(s): `GET /api/v1/marketplace/kitchens`, `GET /api/v1/marketplace/kitchens/{kitchen_id}`, `GET /api/v1/marketplace/menu-items`, `POST /api/v1/marketplace/kitchens/{kitchen_id}/menu-items`, `GET /api/v1/marketplace/meal-plan-matches/{plan_item_id}`, `POST /api/v1/marketplace/meal-plan-matches/{plan_item_id}/link`, `POST /api/v1/marketplace/meal-boxes/checkout`
- Key changes: Seeded 5 Urganch partner kitchens across seeded Urganch delivery zones (32 standardized-portion menu items + kitchen owner account `+998900000004`); filters (`delivery_zone_id`, kcal, protein, `dietary_tag`, `exclude_allergen`, `max_price_uzs`, `max_prep_minutes`, `min_rating`, `fits_remaining_macros=true`); strict portion-standard validation (`422 VALIDATION_ERROR`); ±10% kcal meal-plan-to-order bridge & multi-day meal-box bundle checkout.
- Auth / Errors: `Public` (browse), `Authenticated` (`fits_remaining_macros=true`, plan bridge, meal-box checkout), `Kitchen`/`Admin` (create menu item); `401 UNAUTHORIZED`, `403 FORBIDDEN_ROLE`, `404 NOT_FOUND`, `422 VALIDATION_ERROR`
- BREAKING: None

## 2026-12-19 — PHOTO-01 ready
- Endpoint(s): `POST /api/v1/photo-analyses/analyze`, `POST /api/v1/photo-analyses/{analysis_id}/confirm`, `GET /api/v1/photo-analyses`, `GET /api/v1/photo-analyses/{analysis_id}`
- Key changes: Multipart meal photo upload (JPEG/PNG/WEBP, size validated), DB-first Uzbek dish matching via `DeepSeekVLMPhotoProvider` (`deepseek-flash`, base64 `image_url`, `reasoning_effort="none"`) with automatic local mock fallback (`fallback_used`), failure-safe `draft` state before mandatory user confirm/edit step with dish/gram adjustment and add-ons (`extra_yog`, `non`, `salat`, `qatiq`), storing both raw AI prediction JSON and final corrected values (`was_corrected`) + creating `food_logs` entry on confirm.
- Auth / Errors: `B2C Premium` / `Admin`; `401 UNAUTHORIZED`, `403 PREMIUM_REQUIRED`, `404 NOT_FOUND`, `409 CONFLICT`, `422 VALIDATION_ERROR`
- BREAKING: None

## 2026-12-19 — LOG-01 ready
- Endpoint(s): `GET /api/v1/logs/daily`, `POST /api/v1/logs/from-plan/{item_id}`, `POST /api/v1/logs/manual`, `PATCH/DELETE /api/v1/logs/{log_id}`, `POST /api/v1/logs/{log_id}/favorite`, `GET /api/v1/logs/recents-favorites`, `GET /api/v1/logs/calendar`, `GET /api/v1/logs/adherence`
- Key changes: Daily dashboard (consumed/remaining kcal, P/F/C, water, grouped `nonushta`/`tushlik`/`kechki_ovqat`/`tamaddi` slots), one-tap `from-plan` logging, quick manual logging (catalog dish + `weight_g` / `portion_multiplier` presets, custom recipe, or direct macros), favorites/recents, monthly calendar (`under`/`on_target`/`over`), weekly/monthly adherence stats, and idempotent `auto_log_delivered_order` helper ready for Phase 1C.
- Auth / Errors: `Authenticated`; `401 UNAUTHORIZED`, `404 NOT_FOUND`, `409 CONFLICT`, `422 VALIDATION_ERROR`
- BREAKING: None

## 2026-12-19 — PLAN-01 ready
- Endpoint(s): `POST /api/v1/meal-plans/generate`, `GET /api/v1/meal-plans/active`, `GET /api/v1/meal-plans/{plan_id}`, `POST /api/v1/meal-plans/{plan_id}/items/{item_id}/swap`, `POST /api/v1/meal-plans/{plan_id}/days/{day_index}/regenerate`, `PATCH /api/v1/meal-plans/{plan_id}/items/{item_id}/mode`, `GET/PATCH /api/v1/meal-plans/{plan_id}/grocery-list*`, `PATCH /api/v1/meal-plans/{plan_id}/family-mode`
- Key changes: 1-day (Free/Premium) and 7-day (Premium) Uzbek meal plans bound to real DB `dish_id`s and auto-scaled within ±5% daily kcal via `DeepSeekLLMPlannerProvider` (`deepseek-flash`, JSON mode, `reasoning_effort="none"`) with automatic local mock fallback; single-meal swap & day regenerate; `home_cook`/`partner_order` mode toggle; deduplicated grocery list with persistent `is_checked` & Family Mode (`household_multiplier`) scaling.
- Auth / Errors: `Free` (1-day, 1 swap) / `Premium` (7-day, unlimited swaps, grocery list, family mode); `401 UNAUTHORIZED`, `403 PREMIUM_REQUIRED`, `404 NOT_FOUND`, `422 VALIDATION_ERROR`
- BREAKING: None

## 2026-12-19 — DISH-01 ready
- Endpoint(s): `GET /api/v1/dishes`, `GET /api/v1/dishes/{dish_id}`, `GET /api/v1/ingredients`, `POST /api/v1/recipes/preview-nutrition`, `POST/GET /api/v1/recipes`, `DELETE /api/v1/recipes/{recipe_id}`, `POST /api/v1/admin/dishes`, `PATCH /api/v1/admin/dishes/{dish_id}`, `POST /api/v1/admin/dishes/import`, `GET /api/v1/admin/dishes/export`
- Key changes: Seeded 48 authentic Uzbek dishes (with Xorazm specialties) and 35 canonical ingredients in Uzbek Latin; home/restaurant `DishVariant`s with computed per-portion nutrition; apostrophe-normalized + synonym search (`q`, `category`, `meal_slot`, `exclude_allergen`, `verified_only`, `max_kcal_per_100g`, `limit`, `offset`); live nutrition preview & soft-archived personal recipes; admin bulk import & CSV/JSON export.
- Auth / Errors: `Public` (catalog/search), `Authenticated` (custom recipes), `Admin` (`admin/dishes/*`); `401 UNAUTHORIZED`, `403 FORBIDDEN_ROLE`, `404 NOT_FOUND`, `409 CONFLICT`, `422 VALIDATION_ERROR`
- BREAKING: None

## 2026-12-19 — PROF-01 ready
- Endpoint(s): `GET/PUT /api/v1/profile`, `PATCH /api/v1/profile/targets`, `POST/GET /api/v1/profile/weights`, `POST/GET /api/v1/profile/water`, `GET /api/v1/profile/progress`
- Key changes: Metric onboarding profile (`cm`, `kg`, `ml`, `kcal`), automatic Mifflin-St Jeor `bmr_kcal`, `tdee_kcal`, `calculated_target_kcal`, `protein_g`/`fat_g`/`carbs_g`, `calculated_water_ml`, manual overrides (`effective_*` fields), weight history (`kg`), daily water counter (`ml`), and active streak days (`streak_days`).
- Auth / Errors: `Authenticated`; `401 UNAUTHORIZED`, `404 NOT_FOUND`, `422 VALIDATION_ERROR`
- BREAKING: None

## 2026-12-19 — AUTH-01 ready
- Endpoint(s): `GET /api/v1/auth/pilot-status`, `POST /api/v1/auth/waitlist`, `POST /api/v1/auth/otp/request`, `POST /api/v1/auth/otp/verify`, `POST /api/v1/auth/register`, `POST /api/v1/auth/login`, `POST /api/v1/auth/logout`, `GET /api/v1/auth/me`, `PATCH /api/v1/admin/pilot-mode`, `POST/GET /api/v1/admin/invite-codes`
- Key changes: Phone (`+998XXXXXXXXX`) & email OTP + password auth, DB-tracked revocable JWT sessions (`jti`), server-side RBAC (`b2c`, `kitchen`, `dietitian`, `b2b`, `admin`), Urganch closed-beta waitlist & toggleable invite-code gate (`INVITE_REQUIRED`). Seeded demo accounts (`+998900000001` admin, `+998900000002` free, `+998900000003` premium, password `NutriDemo123!`) and pilot code `URGANCH-PILOT-01`.
- Auth / Errors: `Public` (auth/waitlist/pilot-status), `Authenticated` (`me`/`logout`), `Admin` (`admin/pilot-mode`, `admin/invite-codes`); `401 UNAUTHORIZED`, `403 FORBIDDEN_ROLE`, `403 INVITE_REQUIRED`, `409 CONFLICT`, `422 VALIDATION_ERROR`
- BREAKING: None

## 2026-12-19 — SETUP ready
- Endpoint(s): `GET /health`, `GET /api/v1/meta`
- Key changes: Initialized FastAPI backend scaffold, OpenAPI export (`contracts/openapi.yaml`), uniform JSON error envelope (`error_code`, `message`, `details`), SQLite/Postgres SQLAlchemy setup, Uzbek Latin normalization utilities, and mock-capable adapter interfaces (OTP, LLM meal planner, VLM photo analysis, Payments).
- Auth / Errors: `Public`, standard error payload (`UNAUTHORIZED`, `FORBIDDEN_ROLE`, `PREMIUM_REQUIRED`, `INVITE_REQUIRED`, `VALIDATION_ERROR`, `NOT_FOUND`, `CONFLICT`)
- BREAKING: None

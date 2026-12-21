# Backend Changelog

Append-only log (**newest entry at the top**) documenting every API change for the Flutter frontend agent.

## 2026-12-21 — Sync Mobile Onboarding (`PUT /api/v1/profile`) & Unlock Kundalik Fallback (`ONBOARD-01`, `KUNDALIK-01`)
- Endpoint(s): `PUT /api/v1/profile`, `GET /api/v1/kundalik`, `GET /api/v1/kundalik/check-food`, `GET /api/v1/diet-assignment/current`, `GET /api/v1/onboarding/status`, `POST /api/v1/onboarding/complete`
- Key changes:
  - Updated `PUT /api/v1/profile` to populate missing onboarding step defaults (`city="Urganch"`, `wake_time="07:00"`, `sleep_time="23:00"`, `occupation="general"`, `shift_type="standard_day"`, `diet_pattern="halal"`, `safety_consent=true`, `full_name` fallback when empty) without overwriting existing step inputs, mark onboarding completed (`completed_steps` + `completed_at`), and run deterministic `evaluate_assignment`.
  - Added automatic legacy-profile backfill (`ensure_onboarding_ready` / `backfill_onboarding_from_profile`) so existing users who already saved targets (`UserProfile`) or an active `DietAssignment` immediately unlock `GET /api/v1/kundalik` without re-onboarding, while users mid-way through step-by-step `/onboarding/step/*` remain gated until finished.
- Auth / Errors: Unchanged (`401 UNAUTHORIZED`, `409 ONBOARDING_INCOMPLETE`, `422 VALIDATION_ERROR`)
- BREAKING: None

## 2026-12-20 — AI Onboarding Conclusion (`ONBOARD-01`) & Markdown Newline Preservation (`CHAT-01`)
- Endpoint(s): `POST /api/v1/onboarding/ai-conclusion`, `POST /api/v1/chat/message`
- Key changes:
  - Added `POST /api/v1/onboarding/ai-conclusion` computing BMI (`underweight`/`normal`/`overweight`/`obese`), inferred weight goal, Mifflin-St Jeor targets, deterministic clinical `Parhez stoli` selection, and an AI-authored Markdown conclusion (`conclusion_text` + `key_focus_points`) filtered through `sanitize_chat_reply`.
  - Updated `sanitize_chat_reply()` to preserve `\n` line breaks so AI Markdown headings and bullet lists render cleanly in Flutter chat.
- Auth / Errors: `401 UNAUTHORIZED`, `422 VALIDATION_ERROR`
- BREAKING: None

## 2026-12-20 — AI Memory (`CHAT-01`), Body-Metric History (`PROF-01`), Static Dish/Ingredient PNGs & Kundalik Suggestions
- Endpoint(s): `GET/POST /api/v1/chat/memory`, `PATCH/DELETE /api/v1/chat/memory/{memory_id}`, `GET /api/v1/profile/metric-history`, `GET /api/v1/kundalik`, `GET /api/v1/dishes*`, `GET /api/v1/ingredients`, `GET /api/v1/meal-plans/*`, `GET /static/images/*`
- Key changes:
  - Added `user_ai_memories` table + Alembic migration `0002_memory_metrics_images`; implemented `GET/POST/PATCH/DELETE /api/v1/chat/memory` with compiled `summary_lines` and editable user notes (max 500 chars, max 50 notes/user) injected into `ChatContext` while preserving allergen/forbidden food safety precedence in `sanitize_chat_reply`.
  - Added `body_metric_snapshots` table and `GET /api/v1/profile/metric-history` (newest-first timeline with `changed_fields` and `previous` diff map); auto-recorded in `PUT /api/v1/profile`, `POST /api/v1/profile/weights`, and `PATCH /api/v1/profile/targets`.
  - Committed 53 dish PNGs + 51 ingredient PNGs under `backend/static/images/` served from `/static` (exempt from `X-App-Client-Key`) via `PUBLIC_BASE_URL` (default `https://nutri-ai-6zar.onrender.com`); populated `Dish.image_url`, `Ingredient.image_url`, `GroceryListItemOut.image_url`, `KitchenMenuItem.image_url`, `KundalikItemOut.image_url`/`name_uz`, and top-level `KundalikOut.suggested_meals[]`.
  - Cleaned demo names (`Aziza Rahmonova`, `Sardor Bekchanov`) without `(Bepul)`/`(Premium)` labels.
- Auth / Errors: `401 UNAUTHORIZED`, `404 NOT_FOUND` on missing/unowned AI memory, `422 VALIDATION_ERROR` (blank content or >50 memories)
- BREAKING: None (all new endpoints and additive optional fields)

## 2026-12-19 — Alembic migrations, Meal Plan grouping & constraints, Subscription copy cleanup
- Endpoint(s): `POST /api/v1/meal-plans/generate`, `GET /api/v1/meal-plans/active`, `POST /api/v1/meal-plans/{plan_id}/days/{day_index}/regenerate`, `POST /api/v1/meal-plans/{plan_id}/items/{item_id}/swap`, `GET /api/v1/subscriptions/plans`, `PUT /api/v1/profile`, `PUT /api/v1/onboarding/step/{step_key}`
- Key changes:
  - Added Alembic migration configuration (`backend/alembic.ini`, `backend/alembic/`, `0001_baseline_health`) with composite index `ix_diet_assignments_user_active` and idempotent startup execution (`run_db_migrations`).
  - `MealPlanDayOut` now includes `grouped_meals` (`nonushta`, `tushlik`, `kechki_ovqat`, `tamaddi`) alongside `items` with deduplicated primary slots, empty-body `{}` support on `POST /meal-plans/generate` using `UserProfile`/`DietAssignment` defaults, and server-side rejection of allergen/disliked/table-forbidden dishes across generate/regenerate/swap.
  - Removed `Foto AI` from `GET /api/v1/subscriptions/plans` Premium copy while preserving `/api/v1/photo-analyses/*` dormant on backend; removed exercise intake fields and sport copy while keeping optional `activity_level` default (`moderate`).
- Auth / Errors: `403 PREMIUM_REQUIRED`, `422 VALIDATION_ERROR` on swapping to a forbidden dish
- BREAKING: None (additive `grouped_meals` field on `MealPlanDayOut`)

## 2026-12-19 — Audit fixes: contracts, Alembic, validation, provenance seeding, Kundalik & Chat safety
- Endpoint(s): `PUT/GET /api/v1/profile`, `PUT /api/v1/onboarding/step/{step_key}`, `POST /api/v1/onboarding/complete`, `PATCH /api/v1/profile/diet-inputs`, `GET /api/v1/conditions`, `POST/PATCH /api/v1/admin/conditions*`, `PATCH/POST /api/v1/admin/diet-tables/{table_id}*`, `GET /api/v1/kundalik*`, `POST /api/v1/chat/message`, `GET /api/v1/auth/demo-accounts`
- Key changes:
  - Regenerated `contracts/openapi.yaml` with `components.securitySchemes.HTTPBearer` and all Onboarding, Parhez, Kundalik, Chat, and Admin/Dietitian CRUD routes; added idempotent startup schema checks (`ensure_schema_columns`) for Postgres & SQLite.
  - Legacy `PUT/GET /api/v1/profile` now persists and returns optional `health_conditions`, `medications`, `health_notes` and syncs `OnboardingProfile` + structured rows.
  - Strict validation on `PUT /onboarding/step/*` and `PATCH /profile/diet-inputs` (`HH:MM` schedule/work times, DB city/`delivery_zone_id`, `birth_date` vs `age`, `conditions` vs `no_conditions` conflict rejection, `User.full_name` & normalized rows sync, atomic commits, preserved `trigger_reason` history).
  - Meal-specific `DietTableSlotRule` seeding linked 100% to real DB `dish_id`/`ingredient_id` (including `Yong'oq`/`Yeryong'oq`), specific `reason_uz`, idempotent rule upsert, condition subtypes (`diabetes_type_1`/`2`/`prediabetes`/`gestational_diabetes`), 4 demo personas (`nightshift@nutriai.uz`, `conflict@nutriai.uz`), work-window meal schedules, expanded clinical conflict flags, and Dietitian/Admin table & rule CRUD/audit endpoints.
  - Token-safe food checker returning explicit `verdict="unknown"` (`Bazada topilmadi`) when uncatalogued (no fabricated limit advice), full diet context + server-side allergy/forbidden output filtering in chat, aligned timeouts (`25s` backend / `45s` mobile), `429 RATE_LIMITED` rate limiting, and B2C-only `demo-accounts` aligned with `DEMO_PASSWORD`.
- Auth / Errors: `401 UNAUTHORIZED`, `403 FORBIDDEN_ROLE`, `409 ONBOARDING_INCOMPLETE`, `422 VALIDATION_ERROR`, `429 RATE_LIMITED`
- BREAKING: None (additive `FoodCheckOut.verdict` value `"unknown"` when no catalog record matches)

## 2026-12-19 — ONBOARD-01 / PARHEZ-01 / KUNDALIK-01 added
- Endpoint(s): `GET /api/v1/onboarding/status`, `PUT /api/v1/onboarding/step/{step_key}`, `POST /api/v1/onboarding/complete`, `GET /api/v1/diet-tables`, `GET /api/v1/diet-tables/{id}`, `GET /api/v1/diet-assignment/current`, `GET /api/v1/diet-assignment/history`, `PATCH /api/v1/profile/diet-inputs`, `GET /api/v1/kundalik`, `GET /api/v1/kundalik/check-food`
- Key changes: resumable comprehensive onboarding profile, 15 seeded Pevzner therapeutic diet tables (`stol_1`–`stol_15`, `verified_by_dietitian=false`, `review_status=pending_medical_review`) with slot rules mapped to DB dishes/ingredients, deterministic rule engine with clinician override, priority resolution, hard allergy/dislike exclusion precedence, conflict review flags, metrics/sodium/sugar/fiber/water targets and schedule-derived meal windows, assignment history/audit, Kundalik meal-slot can_eat/limit/avoid with reason tags, apostrophe-normalized food checker, and seeded demo personas (gastritis+nut allergy → stol_1; diabetes → stol_9).
- Auth / Errors: `Authenticated`; `409 ONBOARDING_INCOMPLETE` with missing steps/fields; `401 UNAUTHORIZED`, `422 VALIDATION_ERROR`
- BREAKING: None

## 2026-12-19 — CHAT-01 + demo login directory added
- Endpoint(s): `GET /api/v1/auth/demo-accounts`, `GET /api/v1/chat/status`, `POST /api/v1/chat/message`
- Key changes: public demo-account directory returns seeded `@nutriai.uz` logins with password from `DEMO_PASSWORD` (default `NutriDemo123!`); authenticated nutrition chat uses `DeepSeekNutritionChatProvider` (DeepSeek chat completions with profile context and local Uzbek mock fallback) and avoids exercise advice; chat status exposes active provider.
- Auth / Errors: `Public` (demo accounts, chat status), `Authenticated` (chat message); `401 UNAUTHORIZED`, `422 VALIDATION_ERROR`
- BREAKING: None

## 2026-12-19 — PROD-DEPLOY updated (PostgreSQL + Headless APK Mode)
- Endpoint(s): All endpoints (`X-App-Client-Key` middleware when `APP_CLIENT_KEY` is set; `/health` always exempt)
- Key changes: Added `psycopg2-binary` and `postgres://` → `postgresql://` normalization + `pool_pre_ping=True` for Supabase/Render; disabled `/docs`, `/redoc`, `/openapi.json` when `APP_ENV=production`; added optional `APP_CLIENT_KEY` header gate (`403 FORBIDDEN_CLIENT`) and safe empty `CORS_ORIGINS=""` handling; added `FORBIDDEN_CLIENT` to `ErrorCode`.
- Auth / Errors: `403 FORBIDDEN_CLIENT` when `APP_CLIENT_KEY` is configured and `X-App-Client-Key` header is missing/invalid
- BREAKING: None

## 2026-12-19 — AUTH-01 updated (500 validation fix + `identifier` support)
- Endpoint(s): `POST /api/v1/auth/login`, `POST /api/v1/auth/register`, `POST /api/v1/auth/otp/request`, `POST /api/v1/auth/otp/verify`
- Key changes: Fixed 500 `TypeError` in `RequestValidationError` handler when Pydantic `@model_validator` raises `ValueError`; added optional `identifier` field (auto-resolves phone vs email) on auth request schemas.
- Auth / Errors: `Public`; `422 VALIDATION_ERROR` now serialized cleanly
- BREAKING: None

## 2026-12-19 — ADM-01 ready
- Endpoint(s): `GET/PATCH /api/v1/admin/kitchens*`, `GET /api/v1/admin/menu-items/flagged`, `PATCH /api/v1/admin/menu-items/{item_id}/audit`, `GET/POST/PATCH /api/v1/admin/delivery-zones*`, `GET/PATCH /api/v1/admin/settings`, `GET /api/v1/admin/commercial-overview`, `GET /api/v1/admin/analytics`
- Key changes: Admin partner approvals & commission overrides (`1200–1500` bps), suspicious macro label flagging/audit, configurable delivery zones CRUD, commercial `platform_settings` (`premium_price_uzs`, `default_commission_bps`, `pilot_invite_only`), and full analytics dashboard (users, MAU, active Premium, integer UZS MRR breakdown, GMV, AOV, D7/D30/Month 1–3 retention cohorts, plan adherence, photo correction rate, partner portion accuracy).
- Auth / Errors: `Admin`; `401 UNAUTHORIZED`, `403 FORBIDDEN_ROLE`, `404 NOT_FOUND`, `409 CONFLICT`, `422 VALIDATION_ERROR`
- BREAKING: None

## 2026-12-19 — B2B-01 ready
- Endpoint(s): `GET/PUT /api/v1/b2b/organization`, `GET/POST/PATCH/DELETE /api/v1/b2b/members*`, `POST/GET /api/v1/b2b/bulk-orders`, `GET /api/v1/b2b/orders`, `GET /api/v1/b2b/invoices/export`, `POST/DELETE /api/v1/b2b/organizations/{org_id}/consent`, `GET /api/v1/b2b/clients/{client_user_id}/adherence`
- Key changes: Seeded corporate/fitness organization (`Xorazm Tech Hub & FitClub`, login `+998900000007`) with roster (`seats_limit`, `daily_budget_uzs`, `target_kcal`), bulk & recurring lunch orders, CSV invoice export, and consent-gated fitness club adherence view.
- Auth / Errors: `B2B` / `Admin` (org/roster/bulk/invoices/adherence), `Authenticated` (grant/revoke consent); `401 UNAUTHORIZED`, `403 FORBIDDEN_ROLE`, `404 NOT_FOUND`, `409 CONFLICT`, `422 VALIDATION_ERROR`
- BREAKING: None

## 2026-12-19 — DIET-01 ready
- Endpoint(s): `GET /api/v1/dietitians`, `POST/GET /api/v1/consultations*`, `POST/DELETE /api/v1/dietitians/{dietitian_id}/consent`, `GET /api/v1/dietitians/consents/me`, `GET /api/v1/dietitian/consultations`, `GET /api/v1/dietitian/clients*`, `PATCH /api/v1/dietitian/clients/{client_user_id}/targets`, `POST /api/v1/dietitian/clients/{client_user_id}/meal-plan`
- Key changes: Seeded 2 verified dietitians (`+998900000005`, `+998900000006`), paid 1-on-1 consultations via `MockPaymentProvider`, explicit revocable `ClientConsent`, and strictly consent-gated (`403`) dietitian client summaries, macro target pushes, and custom meal plan prescriptions.
- Auth / Errors: `Public` (`/dietitians`), `Authenticated` (booking & consents), `Dietitian` / `Admin` (client portal); `401 UNAUTHORIZED`, `403 FORBIDDEN_ROLE`, `404 NOT_FOUND`, `422 VALIDATION_ERROR`
- BREAKING: None

## 2026-12-19 — KITCH-01 ready
- Endpoint(s): `GET/PUT /api/v1/kitchen/profile`, `GET/POST/PATCH/DELETE /api/v1/kitchen/menu-items*`, `POST /api/v1/kitchen/menu-items/from-dish/{dish_id}`, `GET /api/v1/kitchen/orders`, `PATCH /api/v1/kitchen/orders/{order_id}/status`, `GET /api/v1/kitchen/orders/{order_id}/packing-label`, `GET /api/v1/kitchen/ledger`
- Key changes: Kitchen profile & Urganch served zones management, strict standardized menu CRUD + cloning templates from Uzbek dishes DB, order queue acceptance/lifecycle, structured packing labels with customer allergens & macros, and integer UZS gross/commission/net payout ledger.
- Auth / Errors: `Kitchen` / `Admin`; `401 UNAUTHORIZED`, `403 FORBIDDEN_ROLE`, `404 NOT_FOUND`, `409 CONFLICT`, `422 VALIDATION_ERROR`
- BREAKING: None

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

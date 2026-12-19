# Backend Changelog

Append-only log (**newest entry at the top**) documenting every API change for the Flutter frontend agent.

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

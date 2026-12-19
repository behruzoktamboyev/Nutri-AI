# Backend Agent Rules — Nutri AI

Read `docs/backend.md`, `docs/Nutr-AI.md`, and `contracts/` before starting any backend or API integration task.

## Single-Repo Branch & UI Boundary Workflow
- Work on feature branches branched off `main` (never commit directly to `main`).
- You own `backend/`, `contracts/`, and backend/API integration glue (`mobile/lib/core/network/`, `mobile/lib/app/`, `mobile/lib/features/*/data/`).
- **STRICT DESIGN LOCK — NEVER touch UI files in:**
  - `mobile/lib/**/presentation/`
  - `mobile/lib/core/theme/`
  - `mobile/lib/core/widgets/`
  - `mobile/lib/l10n/`

## Contract Sync Rules
1. Whenever any backend route, schema, enum, auth guard, or error response is added or changed:
   - Regenerate `contracts/openapi.yaml` using `backend/.venv/bin/python backend/export_openapi.py` (from repo root) so it matches the live FastAPI app 1:1.
   - Update `BE`, `Endpoint(s)`, `Auth / Tier`, and `Notes` in `contracts/FEATURE_STATUS.md` (without overwriting `FE` or `## Frontend Requests / Blockers`).
   - Prepend a concise entry to `contracts/BACKEND_CHANGELOG.md` (newest entry at the top).
2. Never rename or change the type of an existing response field without clearly prefixing `BREAKING:` in `contracts/BACKEND_CHANGELOG.md`.

## Hard Nutri AI Invariants
- **Integer UZS only:** All money fields stored and returned as integer UZS (`*_uzs`, never floats/doubles). Default Premium: `39000` (`39 000 so'm/oy`); commission defaults: `1200`–`1500` bps (`12–15%`), snapshotted on every order with `subtotal_uzs`, `delivery_fee_uzs`, `commission_rate_bps`, `commission_uzs`, `kitchen_payout_uzs`.
- **Metric units exclusively:** `g`, `kg`, `ml`, `cm`, `kcal`.
- **Uzbek Latin only (no Russian):** Normalize Uzbek Latin apostrophe variants (`'`, `‘`, `’`, `` ` ``, omitted) and synonyms (`osh`/`palov`, `shorva`/`sho'rva`) in search. No Russian strings in seed data or API labels.
- **Configurable delivery zones:** Delivery zones are configurable DB entities (seeded for `Urganch`), never hardcoded strings.
- **Server-side RBAC & Premium enforcement:** Enforce roles and Premium entitlements server-side, returning predictable JSON errors with a machine-readable `error_code` (e.g., `UNAUTHORIZED`, `FORBIDDEN_ROLE`, `PREMIUM_REQUIRED`, `INVITE_REQUIRED`, `VALIDATION_ERROR`, `NOT_FOUND`, `CONFLICT`).
- **Adapter pattern:** Keep external services (LLM planner, VLM photo analysis, SMS/OTP, payments) behind typed adapter interfaces with working local mock drivers when API keys are absent.

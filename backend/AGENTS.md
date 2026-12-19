# Backend Agent Rules — Nutri AI

Read `docs/backend.md`, `docs/Nutr-AI.md`, and `contracts/` before starting any backend task.

## Strict Workspace Boundary
- You own `backend/`, `contracts/`, and backend/root agent docs (`AGENTS.md`, `GEMINI.md`).
- **NEVER create, edit, or delete any file inside `mobile/`.**

## Permanent Contract Sync Rules
1. **Sync the contract before finishing any task** that adds, changes, or removes an endpoint, field, enum, auth guard, or error response:
   - Regenerate `contracts/openapi.yaml` using `backend/.venv/bin/python backend/export_openapi.py` (from repo root) so it matches the live FastAPI code 1:1.
   - Update only the `BE`, `Endpoint(s)`, `Auth / Tier`, and `Notes` columns in `contracts/FEATURE_STATUS.md`. **Never overwrite the `FE` column.**
   - Prepend a concise entry to `contracts/BACKEND_CHANGELOG.md` (newest entry at the top) using:
     ```markdown
     ## YYYY-MM-DD — <FEATURE-ID> <ready|updated|breaking>
     - Endpoint(s): `METHOD /api/v1/...`
     - Key changes: <fields, query params, enums, pagination>
     - Auth / Errors: `<roles>`, `<401/403 + error_code values>`
     - BREAKING: <"None" or exact changed/removed field + type>
     ```
2. **Never rename or change the type of an existing response field** without clearly prefixing `BREAKING:` in `contracts/BACKEND_CHANGELOG.md`.
3. **Check `## Frontend Requests / Blockers`** in `contracts/FEATURE_STATUS.md` at the start of every task and resolve or respond to any open items.

## Hard Nutri AI Invariants
- **Integer UZS only:** All money fields stored and returned as integer UZS (`*_uzs`, never floats/doubles). Default Premium: `39000` (`39 000 so'm/oy`); commission defaults: `1200`–`1500` bps (`12–15%`), snapshotted on every order with `subtotal_uzs`, `delivery_fee_uzs`, `commission_rate_bps`, `commission_uzs`, `kitchen_payout_uzs`.
- **Metric units exclusively:** `g`, `kg`, `ml`, `cm`, `kcal`.
- **Uzbek Latin only (no Russian):** Normalize Uzbek Latin apostrophe variants (`'`, `‘`, `’`, `` ` ``, omitted) and synonyms (`osh`/`palov`, `shorva`/`sho'rva`) in search. No Russian strings in seed data or API labels.
- **Configurable delivery zones:** Delivery zones are configurable DB entities (seeded for `Urganch`), never hardcoded strings.
- **Server-side RBAC & Premium enforcement:** Enforce roles and Premium entitlements server-side, returning predictable JSON errors with a machine-readable `error_code` (e.g., `UNAUTHORIZED`, `FORBIDDEN_ROLE`, `PREMIUM_REQUIRED`, `INVITE_REQUIRED`, `VALIDATION_ERROR`, `NOT_FOUND`, `CONFLICT`).
- **Adapter pattern:** Keep external services (LLM planner, VLM photo analysis, SMS/OTP, payments) behind typed adapter interfaces with working local mock drivers when API keys are absent.

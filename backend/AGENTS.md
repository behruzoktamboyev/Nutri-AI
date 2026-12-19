# Backend Agent Rules — Nutri AI

Read `docs/backend.md`, `docs/Nutr-AI.md`, and `contracts/` before starting any backend task.

## Strict Workspace Boundary
- You own `backend/`, `contracts/`, and backend/root agent docs (`AGENTS.md`, `GEMINI.md`).
- **NEVER create, edit, or delete any file inside `mobile/`.**
- **NEVER merge `backend/`, `docs/`, or any backend code into `main`.**

## Permanent Two-Way `contracts/` Sync Workflow
Keep `backend` as the source of truth for `contracts/openapi.yaml`, `contracts/BACKEND_CHANGELOG.md`, and the `Endpoint(s)`, `Auth / Tier`, `BE`, and `Notes` columns of `contracts/FEATURE_STATUS.md`.
Keep `main` as the source of truth for `contracts/FRONTEND_CHANGELOG.md`, the `FE` column of `contracts/FEATURE_STATUS.md`, and `## Frontend Requests / Blockers`.

1. **START of every task (`main` → `backend`):**
   - Run `git fetch origin` and inspect `git diff backend origin/main -- contracts/`.
   - Pull in any new frontend updates from `origin/main`—specifically `contracts/FRONTEND_CHANGELOG.md`, the `FE` column of `contracts/FEATURE_STATUS.md`, and `## Frontend Requests / Blockers`—without overwriting backend work.
   - Read and address any open frontend requests/blockers before writing code.

2. **DURING task — keep contracts aligned:**
   - Never rename or change the type of an existing response field without clearly prefixing `BREAKING:` in `contracts/BACKEND_CHANGELOG.md`.
   - When adding, changing, or removing any endpoint, field, enum, auth guard, or error response, update the contract files cleanly before finishing.

3. **END of every task (`backend` → `main`):**
   - Regenerate `contracts/openapi.yaml` using `backend/.venv/bin/python backend/export_openapi.py` (from repo root) so it matches the live FastAPI code 1:1.
   - Prepend a concise entry to `contracts/BACKEND_CHANGELOG.md` (newest entry at the top) using:
     ```markdown
     ## YYYY-MM-DD — <FEATURE-ID> <ready|updated|breaking>
     - Endpoint(s): `METHOD /api/v1/...`
     - Key changes: <fields, query params, enums, pagination>
     - Auth / Errors: `<roles>`, `<401/403 + error_code values>`
     - BREAKING: <"None" or exact changed/removed field + type>
     ```
   - Update **ONLY** the `BE`, `Endpoint(s)`, `Auth / Tier`, and `Notes` columns in `contracts/FEATURE_STATUS.md`. **Never overwrite the `FE` column.**
   - Commit and push your work to `origin/backend`.
   - Immediately sync **ONLY** `contracts/` to `main`:
     1. `git checkout main && git pull --rebase origin main`
     2. Check if `origin/main` received any newer frontend edits while you were working; if so, preserve/merge the `FE` column, `## Frontend Requests / Blockers`, and `contracts/FRONTEND_CHANGELOG.md` so nothing from `main` is overwritten.
     3. Copy only `contracts/` from `backend` (`git checkout backend -- contracts/openapi.yaml contracts/FEATURE_STATUS.md contracts/BACKEND_CHANGELOG.md contracts/FRONTEND_CHANGELOG.md`), re-applying any newer `origin/main` frontend edits if needed.
     4. Verify `git status --short` shows **only** `contracts/*` (never `backend/`, `docs/`, or `mobile/`).
     5. Stage only `contracts/`, commit (`chore(contracts): sync from backend`), push `origin/main` (if rejected because frontend just pushed, re-pull with `--rebase`, preserve frontend's `FE` edits, and push again), and switch straight back to `backend` (`git checkout backend`).

## Hard Nutri AI Invariants
- **Integer UZS only:** All money fields stored and returned as integer UZS (`*_uzs`, never floats/doubles). Default Premium: `39000` (`39 000 so'm/oy`); commission defaults: `1200`–`1500` bps (`12–15%`), snapshotted on every order with `subtotal_uzs`, `delivery_fee_uzs`, `commission_rate_bps`, `commission_uzs`, `kitchen_payout_uzs`.
- **Metric units exclusively:** `g`, `kg`, `ml`, `cm`, `kcal`.
- **Uzbek Latin only (no Russian):** Normalize Uzbek Latin apostrophe variants (`'`, `‘`, `’`, `` ` ``, omitted) and synonyms (`osh`/`palov`, `shorva`/`sho'rva`) in search. No Russian strings in seed data or API labels.
- **Configurable delivery zones:** Delivery zones are configurable DB entities (seeded for `Urganch`), never hardcoded strings.
- **Server-side RBAC & Premium enforcement:** Enforce roles and Premium entitlements server-side, returning predictable JSON errors with a machine-readable `error_code` (e.g., `UNAUTHORIZED`, `FORBIDDEN_ROLE`, `PREMIUM_REQUIRED`, `INVITE_REQUIRED`, `VALIDATION_ERROR`, `NOT_FOUND`, `CONFLICT`).
- **Adapter pattern:** Keep external services (LLM planner, VLM photo analysis, SMS/OTP, payments) behind typed adapter interfaces with working local mock drivers when API keys are absent.

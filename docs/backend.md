We are building **Nutri AI** (personalized nutrition, Uzbek dish DB, and standardized-portion meal delivery for Urgench, Uzbekistan) as a two-person team:
- You own the **backend** (`backend/`).
- My teammate owns the **Flutter Android frontend** (`mobile/`).

We coordinate **exclusively** through a shared `contracts/` directory in this repo so both AI agents always stay in sync without manual copy-pasting.

## Do this right now (one-time setup)
1. Inspect the repository structure. Create `contracts/` if it does not exist yet (never overwrite existing content from the frontend side).
2. Create or verify these three contract files:
   - `contracts/openapi.yaml` — OpenAPI 3.x spec covering every endpoint, request/response schema, enum, query parameter, auth requirement, and error payload. If the backend framework can auto-export OpenAPI, set up a script/command to regenerate it cleanly.
   - `contracts/FEATURE_STATUS.md` — a shared tracking table with columns:
     `| ID | Feature | Endpoint(s) | Auth / Tier | BE | FE | Notes |`
     If empty, seed rows for the core Nutri AI modules: `AUTH-01` (phone/OTP auth & pilot invite gate), `PROF-01` (biometrics, BMR/TDEE, weight/water tracking), `DISH-01` (Uzbek dish DB & apostrophe-normalized search), `PLAN-01` (AI 1/7-day meal plans, swaps, grocery list, family scaling), `LOG-01` (calorie/macro diary & order auto-log), `PHOTO-01` (AI meal photo analysis + manual edit), `MKT-01` (Urgench partner kitchens & standardized menus), `ORD-01` (cart, checkout, lifecycle, portion review), `PAY-01` (payment mock/adapter & commission snapshots), `SUB-01` (Free vs Premium `39 000 so'm/oy` entitlements), `DIET-01` (dietitian consultations & consent-gated client plans), `KITCH-01` (partner kitchen portal, menu CRUD, packing label, payout ledger), `B2B-01` (corporate bulk orders & gym/fitness portal), `ADM-01` (admin console, MAU/MRR/retention cohorts, pricing/commission settings).
     Set `BE` values to `todo` / `in-progress` / `ready` accurately based on what actually exists in code. Also add a `## Frontend Requests / Blockers` section at the bottom if it doesn't exist.
   - `contracts/BACKEND_CHANGELOG.md` — append-only log (**newest entry at the top**) documenting every API change for the Flutter agent.
3. Create `backend/AGENTS.md` (and a thin root `AGENTS.md` if missing) containing the permanent rules below. If this coding environment reads a different instruction file name (such as `GEMINI.md`, `CLAUDE.md`, or `.cursorrules`), add a one-line pointer in that file telling the agent to read `backend/AGENTS.md` and `contracts/` first.

## Permanent rules for every backend task
1. **Sync the contract before finishing any task** that adds, changes, or removes an endpoint, field, enum, auth guard, or error response:
   - Regenerate or update `contracts/openapi.yaml` so it matches the live code 1:1.
   - Update only the `BE`, `Endpoint(s)`, `Auth / Tier`, and `Notes` columns in `contracts/FEATURE_STATUS.md`. **Never overwrite the `FE` column.**
   - Prepend a concise entry to `contracts/BACKEND_CHANGELOG.md` using this format:
     ```markdown
     ## YYYY-MM-DD — <FEATURE-ID> <ready|updated|breaking>
     - Endpoint(s): `METHOD /api/v1/...`
     - Key changes: <fields, query params, enums, pagination>
     - Auth / Errors: `<roles>`, `<401/403 + error_code values>`
     - BREAKING: <"None" or exact changed/removed field + type>
     ```
2. **Never rename or change the type of an existing response field** without clearly prefixing `BREAKING:` in `contracts/BACKEND_CHANGELOG.md`.
3. **Check `## Frontend Requests / Blockers`** in `contracts/FEATURE_STATUS.md` at the start of every task and resolve or respond to any open items.
4. **Hard Nutri AI invariants:**
   - All money fields stored and returned as **integer UZS** (`*_uzs`, never floats/doubles). Default Premium: `39000` (`39 000 so'm/oy`); commission defaults: `1200`–`1500` bps (`12–15%`), snapshotted on every order with `subtotal_uzs`, `delivery_fee_uzs`, `commission_rate_bps`, `commission_uzs`, `kitchen_payout_uzs`.
   - Metric units exclusively (`g`, `kg`, `ml`, `cm`, `kcal`).
   - Normalize Uzbek Latin apostrophe variants (`'`, `‘`, `’`, `` ` ``, omitted) and synonyms (`osh`/`palov`, `shorva`/`sho'rva`) in search. No Russian strings in seed data or API labels.
   - Delivery zones are configurable DB entities (seeded for `Urganch`), never hardcoded strings.
   - Enforce RBAC and Premium entitlements **server-side**, returning predictable JSON errors with a machine-readable `error_code` (e.g., `UNAUTHORIZED`, `FORBIDDEN_ROLE`, `PREMIUM_REQUIRED`, `INVITE_REQUIRED`, `VALIDATION_ERROR`).
   - Keep external services (LLM planner, VLM photo analysis, SMS/OTP, payments) behind adapter interfaces with working local mock drivers when API keys are absent.
5. Do not edit files inside `mobile/`.

Once setup is complete, report:
- Which contract/rule files you created or updated
- How to regenerate `contracts/openapi.yaml`
- Which feature IDs are currently `BE: ready` vs `todo`

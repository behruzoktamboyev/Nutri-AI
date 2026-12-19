# Backend Changelog

Append-only log (**newest entry at the top**) documenting every API change for the Flutter frontend agent.

## 2026-12-19 — SETUP ready
- Endpoint(s): `GET /health`, `GET /api/v1/meta`
- Key changes: Initialized FastAPI backend scaffold, OpenAPI export (`contracts/openapi.yaml`), uniform JSON error envelope (`error_code`, `message`, `details`), SQLite/Postgres SQLAlchemy setup, Uzbek Latin normalization utilities, and mock-capable adapter interfaces (OTP, LLM meal planner, VLM photo analysis, Payments).
- Auth / Errors: `Public`, standard error payload (`UNAUTHORIZED`, `FORBIDDEN_ROLE`, `PREMIUM_REQUIRED`, `INVITE_REQUIRED`, `VALIDATION_ERROR`, `NOT_FOUND`, `CONFLICT`)
- BREAKING: None

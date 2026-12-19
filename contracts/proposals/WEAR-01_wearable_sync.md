# WEAR-01 — Wearable & Health Platform Sync (Proposal)

- Status: **Proposed** (not implemented, not yet part of `openapi.yaml`)
- Owner: Backend
- Suggested feature ID: `WEAR-01`
- Auth / Tier: B2C / Authenticated; basic daily sync free in pilot, optional Premium gate for vendor cloud sync and advanced trends

## 1. Goal

Let a B2C user connect smartwatches, fitness bands, and smart scales so that activity, sleep, and weight data can be shown alongside Nutri AI nutrition data.

Supported data categories:

- `active_energy_kcal`
- `resting_energy_kcal`
- `steps`
- `sleep_minutes`
- `weight_kg`
- `resting_heart_rate_bpm`
- `distance_m`

Canonical units only: `kcal`, `steps`, `minutes`, `kg`, `bpm`, `m`.

## 2. Integration model

Use the existing adapter pattern (same approach as OTP, LLM, VLM, payments).

### Phase 1 — Phone health hubs (MVP)

- `apple_health` via HealthKit on iOS.
- `health_connect` via Health Connect on Android.
- Mobile reads permitted samples from the platform health store and posts normalized batches to `POST /api/v1/wearables/sync`.
- No vendor OAuth required. Covers Apple Watch, Wear OS, Galaxy Watch, and trackers that write into the platform health store.

### Phase 2 — Direct vendor cloud adapters

- `garmin`, `fitbit`, `samsung_health`, `withings`, `polar`, `suunto`.
- OAuth authorization, scheduled backfill, and signed webhooks.
- Each vendor normalizes data to the same internal `WearableSample` pipeline and daily summaries.

Add a deterministic **mock driver** (`WEARABLE_DRIVER=mock`) that seeds ~30 days of realistic steps, active energy, sleep, and weight for demo accounts when no API keys are configured. Never silently fake a successful live connection.

## 3. Data model

### `wearable_providers`

- `id`, `code` (unique), `display_name`
- `auth_type`: `native_sdk` | `oauth2`
- `capabilities`: JSON list of supported metric codes
- `is_active`, `config` JSON
- `created_at`, `updated_at`

### `wearable_connections`

- `id`, `user_id` FK, `provider_id` FK
- `external_user_id` nullable
- `status`: `connected` | `needs_reauth` | `revoked` | `error`
- `scopes` JSON list
- `enabled_metrics` JSON list
- `is_primary_activity_source` boolean
- `auto_sync` boolean
- `access_token_encrypted`, `refresh_token_encrypted`, `token_expires_at`
- `sync_cursor`, `last_synced_at`, `last_error`
- `created_at`, `updated_at`
- Unique: `(user_id, provider_id)`

### `wearable_consents`

- `id`, `user_id`, `connection_id`, `metric`, `granted`, `granted_at`, `revoked_at`
- Explicit opt-in and revocation history per metric category.

### `wearable_samples`

- `id`, `user_id`, `connection_id`, `provider_code`
- `external_sample_id`
- `metric`, `value`, `unit`
- `start_at` (UTC), `end_at` (UTC), `local_date` (user timezone)
- `source_device`, `source_app`
- `raw_payload` JSON nullable (minimized; optional retention)
- `dedupe_key` (unique or indexed), `recorded_at`, `created_at`

Invariants:

- Upsert idempotently on `(user_id, provider_code, metric, external_sample_id)`.
- Validate units, value ranges, and intervals. Reject negative/implausible values, intervals longer than 24 hours, unknown units, and batches over the configured limit (suggested 1,000 samples).
- Store timestamps in UTC. Roll up by the user's IANA timezone (default `Asia/Tashkent`, stored on profile/settings).
- To avoid double counting across Apple Health/Health Connect and direct vendor connections:
  - allow one `is_primary_activity_source` for `active_energy_kcal` and `steps`;
  - deduplicate overlapping intervals by source device + interval;
  - record per-metric provenance in the daily summary.
- Sleep intervals crossing midnight are assigned to the local date on which sleep ends (wake date).

### `wearable_daily_summaries`

- `user_id`, `local_date`, `timezone`
- `active_energy_kcal`, `resting_energy_kcal`, `steps`, `sleep_minutes`
- `latest_weight_kg`, `resting_heart_rate_bpm`, `distance_m`
- `provenance` JSON (which provider supplied each metric)
- `updated_at`
- Unique: `(user_id, local_date)`
- Rebuildable projection from `wearable_samples`; recalculate affected dates after late-arriving samples.

### `wearable_sync_runs`

- `id`, `connection_id`, `trigger`: `mobile_batch` | `scheduled` | `webhook` | `manual`
- `range_start`, `range_end`, `status`
- `accepted_count`, `duplicate_count`, `rejected_count`
- `cursor`, `error`, `started_at`, `finished_at`

## 4. API proposal (prefix: `/api/v1/wearables`)

### `GET /providers`

Returns active providers, auth type, capabilities, and whether available in the current environment. Public or authenticated.

### `GET /connections`

Returns the current user's connections with status, enabled metrics, `last_synced_at`, and provider metadata. Tokens must never be returned.

### `POST /connections`

Request:

```json
{
  "provider": "apple_health",
  "enabled_metrics": ["active_energy_kcal", "steps", "sleep_minutes", "weight_kg"],
  "external_user_id": null
}
```

- For `native_sdk` providers: create/update the connection and return connection metadata.
- For `oauth2` providers: return an authorization URL; complete through `/oauth/callback` or a provider-specific route.

### `PATCH /connections/{connection_id}`

Update `enabled_metrics`, `auto_sync`, or `is_primary_activity_source`.

### `DELETE /connections/{connection_id}`

- Revoke the connection and encrypted tokens.
- Query `delete_samples=true` deletes raw samples and rebuilds summaries; default behavior should also remove or anonymize health data per retention policy.

### `POST /connections/{connection_id}/sync`

Start a server-side backfill/sync for OAuth providers. Returns sync run metadata and job status.

### `POST /sync`

Batch ingest from the mobile app or adapter.

Request:

```json
{
  "provider": "apple_health",
  "connection_id": 12,
  "sync_run_id": "uuid",
  "samples": [
    {
      "external_id": "HK-8F2C...",
      "metric": "active_energy_kcal",
      "value": 42.5,
      "unit": "kcal",
      "start_at": "2026-12-18T19:00:00Z",
      "end_at": "2026-12-18T20:00:00Z",
      "source_device": "Apple Watch",
      "source_app": "com.apple.Health"
    }
  ],
  "next_cursor": "optional"
}
```

Response:

```json
{
  "sync_run_id": "uuid",
  "accepted": 1,
  "duplicates": 0,
  "rejected": [],
  "daily_summaries": [],
  "last_synced_at": "2026-12-19T08:20:00Z"
}
```

- Idempotency: dedupe by `sync_run_id`/`external_id`; repeated batch submissions must not create duplicate samples.
- Return rejected sample indexes with stable error codes and messages.

### `GET /summary?date=YYYY-MM-DD`

Returns one daily summary including `provenance` and `last_synced_at`.

### `GET /timeseries?metric=steps&from=...&to=...&granularity=day`

Returns rollup series for History/Insights. Restrict to supported metrics and a maximum range.

### `POST /webhooks/{provider}`

- Provider signature verification, replay-window check, idempotent event handling.
- Enqueue a sync job; return 202 quickly.

## 5. Dashboard read-model integration

When `LOG-01` is implemented, expose a single daily read model (suggested `GET /api/v1/dashboard?date=YYYY-MM-DD`) or extend the daily log summary:

```json
{
  "date": "2026-12-19",
  "energy": {
    "target_kcal": 2200,
    "consumed_kcal": 1180,
    "burned_kcal": 330,
    "activity_credit_kcal": 0,
    "budget_kcal": 2200,
    "remaining_kcal": 1020,
    "include_activity_credit": false
  },
  "activity": {
    "steps": 7842,
    "active_energy_kcal": 330,
    "sleep_minutes": 452,
    "latest_weight_kg": 72.4,
    "source": "apple_health",
    "synced_at": "2026-12-19T08:20:00Z"
  }
}
```

Semantics:

- `burned_kcal` is shown as context. Do **not** automatically add wearable burn to the calorie budget: `effective_target_kcal` already includes the profile's TDEE activity multiplier, so silent add-back double-counts.
- Dynamic add-back is opt-in via profile/settings:
  - `include_activity_credit` (default `false`)
  - `activity_credit_cap_kcal` (optional cap; e.g. 50% of `active_energy_kcal` or a configured maximum)
- When enabled:
  - `activity_credit_kcal = min(burned_kcal, activity_credit_cap_kcal)`
  - `budget_kcal = target_kcal + activity_credit_kcal`
  - `remaining_kcal = budget_kcal - consumed_kcal`
- If wearable weight sync is enabled, insert/upsert into `weight_logs` with source `wearable` and a `external_sample_id`; update `current_weight_kg` only when the measurement is newer than the latest existing weight entry.
- Keep the wearables summary endpoint independent of food-log internals so `LOG-01` can compose it without circular dependencies.

## 6. Adapter interface

Suggested protocol:

```python
class WearableProvider(Protocol):
    code: str
    capabilities: set[str]

    def build_authorize_url(self, state: str, scopes: list[str]) -> str: ...
    def exchange_code(self, code: str) -> TokenBundle: ...
    def fetch_samples(self, connection, since, until) -> list[RawSample]: ...
    def verify_webhook(self, headers, body) -> bool: ...
```

`RawSample` normalizes every provider into `(external_id, metric, value, unit, start_at, end_at, source_device, source_app)`.
`MockWearableProvider` implements the same protocol and deterministic seeded data.

Suggested backend layout (adapt to actual backend structure):

```text
app/adapters/wearables/base.py
app/adapters/wearables/mock.py
app/adapters/wearables/apple_health.py   # mobile hub registration/config only
app/adapters/wearables/health_connect.py # mobile hub registration/config only
app/adapters/wearables/garmin.py         # phase 2
app/adapters/wearables/fitbit.py         # phase 2
app/modules/wearables/{router,service,repository,models,schemas}.py
```

## 7. Security, privacy, entitlements

- Encrypt OAuth tokens at rest using an env-configured key/KMS; redact tokens from logs and API responses.
- Explicit per-metric consent before ingest; unlink revokes access immediately.
- All user endpoints scope by `current_user.id`; user A must never read or mutate user B's connections, samples, or summaries.
- Do not expose wearable health data to dietitian or B2B portals without existing revocable client consent.
- Add feature flags in `platform_settings`: `wearables_enabled`, provider-specific availability, optional Premium gating.
- Suggested tiering: basic daily activity sync free; vendor cloud sync, sleep/HR trends, and extended history Premium (server-side `PREMIUM_REQUIRED` when gated).
- Rate-limit sync batches and webhook endpoints; reject invalid signatures and replayed webhook IDs.

## 8. Contract and documentation updates when accepted

- `contracts/FEATURE_STATUS.md`: add `WEAR-01` row with endpoint list and `BE=todo`.
- `contracts/openapi.yaml`: add `/api/v1/wearables/*` paths and schemas.
- Extend `GET /api/v1/meta` `providers` with active wearable driver metadata (additive field, keep existing clients compatible).
- Profile/settings: add `timezone`, `include_activity_credit`, `activity_credit_cap_kcal`.
- `contracts/BACKEND_CHANGELOG.md`: append the change when implemented.
- Mobile side (separate task): add HealthKit/Health Connect permissions, background sync, and repository/feature-flag integration.

## 9. Test checklist

- Unit: unit normalization, range validation, timezone/local-date rollup, sleep crossing midnight, dedupe/idempotency, activity-credit cap arithmetic, weight-source precedence.
- Integration: mobile batch sync accepted/duplicate/rejected counts; repeated batch does not duplicate; stale/late sample rebuilds affected day; disconnect revokes tokens; `delete_samples=true` removes raw data; user isolation.
- Mock E2E: seed demo account with 30 days of wearable data, render daily summary and history timeseries without any API keys.
- Contract: OpenAPI export and snapshot tests match the implemented schemas.

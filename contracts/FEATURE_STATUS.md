# Nutri AI — Feature Status Contract

> Backend updates `Endpoint(s)`, `Auth / Tier`, `BE`, and `Notes` only. **Never overwrite `FE`.**
> Status values: `todo` | `in-progress` | `ready`

| ID | Feature | Endpoint(s) | Auth / Tier | BE | FE | Notes |
| --- | --- | --- | --- | --- | --- | --- |
| AUTH-01 | Phone/OTP auth & pilot invite gate | `/api/v1/auth/*`, `/api/v1/admin/pilot-mode`, `/api/v1/admin/invite-codes` | Public / Authenticated / Admin | ready | ready | OTP + email/phone login, JWT session revocation, waitlist & Urganch pilot invite gate |
| PROF-01 | Biometrics, BMR/TDEE, weight/water tracking | `/api/v1/profile`, `/api/v1/profile/*` | B2C / Authenticated | ready | ready | Mifflin-St Jeor BMR/TDEE/macros/water, manual target overrides, weight/water logs & streak |
| DISH-01 | Uzbek dish DB & apostrophe-normalized search | `/api/v1/dishes/*`, `/api/v1/ingredients`, `/api/v1/recipes/*`, `/api/v1/admin/dishes/*` | Public / Authenticated / Admin | ready | ready | 48 seeded Uzbek dishes + home/restaurant variants, apostrophe & synonym search, custom recipes, JSON/CSV export |
| PLAN-01 | AI 1/7-day meal plans, swaps, grocery list, family scaling | `/api/v1/meal-plans/*` | Free (1-day, 1 swap) / Premium (7-day, unlimited swaps, grocery, family) | ready | ready | Real DB `dish_id` plans, ±5% kcal scaling, `home_cook`/`partner_order` toggle, Family Mode & DeepSeek + mock fallback |
| LOG-01 | Calorie/macro diary & order auto-log | `/api/v1/logs/*` | B2C / Authenticated | ready | ready | Daily dashboard, one-tap planned log, 0.5x/1x/1.5x & custom macros, favorites/recents, calendar, adherence, order auto-log helper |
| PHOTO-01 | AI meal photo analysis + manual edit | `/api/v1/photo-analyses/*` | B2C / Premium | ready | in-progress | Draft upload + DeepSeek VLM/mock fallback, mandatory confirm/edit + add-ons, raw vs final tracking (`403 PREMIUM_REQUIRED`) |
| MKT-01 | Urgench partner kitchens & standardized menus | `/api/v1/marketplace/*` | Public / Authenticated / Kitchen / Admin | ready | in-progress | 5 seeded Urganch kitchens (32 standardized menu items), `fits_remaining_macros=true`, strict portion validation (`422`), ±10% plan bridge & meal-box bundles |
| ORD-01 | Cart, checkout, lifecycle, portion review | `/api/v1/cart/*`, `/api/v1/orders/*` | B2C / Kitchen / Admin | ready | in-progress | Stock decrement, lifecycle timestamps (`pending`→`delivered`), auto-log to `food_logs` on delivery, post-delivery `portion_accurate` review |
| PAY-01 | Payment mock/adapter & commission snapshots | `/api/v1/payments/*`, `/api/v1/orders/checkout` | B2C / Authenticated | ready | in-progress | `payme`/`click`/`uzum`/`cash_on_delivery` mock/adapter + immutable `subtotal_uzs`, `delivery_fee_uzs`, `commission_rate_bps` (1200–1500), `commission_uzs`, `kitchen_payout_uzs` |
| SUB-01 | Free vs Premium `39 000 so'm/oy` entitlements | `/api/v1/subscriptions/*` | Public / B2C | ready | in-progress | Plans, live DB Premium upgrade/trial/promo (`URGANCH30`), cancel, integer UZS billing history, immediate unlock across PLAN-01 & PHOTO-01 |
| DIET-01 | Dietitian consultations & consent-gated client plans | `/api/v1/dietitians/*`, `/api/v1/consultations/*`, `/api/v1/dietitian/*` | Public / B2C / Dietitian / Admin | ready | in-progress | 2 seeded verified dietitians, paid consultation booking, explicit revocable consent (`403` without consent), macro target & meal plan push |
| KITCH-01 | Partner kitchen portal, menu CRUD, packing label, payout ledger | `/api/v1/kitchen/*` | Kitchen / Admin | ready | todo | Kitchen profile/zones, strict portion menu CRUD + Uzbek dish template clone, order queue, packing label w/ customer allergens, integer UZS payout ledger |
| B2B-01 | Corporate bulk orders & gym/fitness portal | `/api/v1/b2b/*` | B2B / B2C (consent) / Admin | ready | todo | Seeded Urganch org + roster (`seats_limit`), bulk & recurring schedules, CSV invoice export, consent-gated fitness adherence |
| ADM-01 | Admin console, MAU/MRR/retention cohorts, pricing/commission settings | `/api/v1/admin/*` | Admin | ready | todo | Kitchen approval/commission override, macro label audit, delivery zones CRUD, commercial settings, MAU/MRR/D7-D30-M3 retention & quality analytics |

## Frontend Requests / Blockers

- _None yet._

# Nutri AI — UI/UX Guidelines (Flutter Android)

> **Mandatory.** Every screen, widget, and flow in `mobile/` must follow this document.
> Material Design 3–inspired, clean and minimal, Uzbek Latin primary UI, metric units, integer UZS.
> If a rule here conflicts with `contracts/openapi.yaml`, the contract wins for data/endpoints; this doc wins for visuals/UX.

---

## 1. Product in one line

**Nutri AI** — *"Sog'lom hayot — aqlli tanlov bilan!"* — personal nutrition, canonical Uzbek dish database, AI meal plans, and standardized-portion meal delivery starting in **Urganch**, Uzbekistan.

> **Current scope (19 Dec 2026):** Photo-based calorie tracking is **deferred**. Do not show camera entry points, camera FABs, or `Foto AI` actions in navigation, Home, Diary, onboarding, or paywall copy in the current build. Meal logging uses search, manual entry, plan check-off, and recent/favorite re-log.

**Users:**
| Role | Primary job in the app |
|---|---|
| B2C user | Track weight/water/food, get AI meal plans, order standardized meals |
| Partner kitchen (`Oshxona`) | Manage kitchen profile, standardized menu CRUD, incoming orders + packing labels, payouts |
| Dietitian (`Dietolog`) | See consented clients, share personal plans, consultations |
| B2B organization (`Korporativ / Fitnes`) | Employees/seats, budgets, bulk/recurring orders, monthly CSV invoice |
| Admin | Uzbek dish DB, kitchens/commissions/zones, pricing/invites, analytics dashboard |

---

## 2. Design principles

1. **Calm and food-first.** White/neutral surfaces, generous spacing, real dish/meal emphasis. No visual noise.
2. **One primary action per screen.** Forest green FilledButton is the single strongest element.
3. **Numbers are scannable.** Calories and macros use tabular figures; money always formatted (`39 000 so'm`).
4. **Local by default.** Uzbek dish names, Urganch zones, so'm, metric units. Uzbek Latin only in UI and mock/seed text. **Never Russian.**
5. **Never lose the user.** Loading skeletons, empty states with one action, actionable errors.
6. **Material, not generic.** Use Material 3 components: `NavigationBar`, `TopAppBar`, `FilledButton`, `OutlinedButton`, `TextButton`, `FilledTextField`, `Card`, `SegmentedButton`, `FilterChip`, `ModalBottomSheet`, `SnackBar`, `AlertDialog`, `TabBar`, `NavigationRail` (tablet). No iOS/Cupertino styling.
7. **Frictionless logging.** Logging a meal should take only a quick search, manual entry, or one-tap plan check-off; recent/favorite meals support one-tap re-logging. Photo-based calorie tracking is deferred and must not appear in primary navigation.
8. **Earn trust with clarity.** Show portion weights, confidence, sources/verified badges, and billing terms before payment. Never hide recurring charges or lose a logged meal on failure.

---

## 3. Visual system

### 3.1 Color tokens

Define as `ThemeData` ColorScheme + custom `NutriColors` extension. Never hardcode colors in widgets.

| Token | Hex | Usage |
|---|---|---|
| `primary` | `#1B4332` | Forest green — app bar brand, primary buttons, active nav |
| `onPrimary` | `#FFFFFF` | Text/icons on primary |
| `primaryContainer` | `#D8F3DC` | Soft green chips, selected nav indicator, info banners |
| `onPrimaryContainer` | `#081C15` | Text on primaryContainer |
| `secondary` | `#2D6A4F` | Secondary emphasis, links, progress start |
| `accent` (tertiary) | `#52B788` | Bright leaf green — accents, positive deltas, highlights, selected chips |
| `onAccent` | `#06210F` | Text/icons on bright accent |
| `accentContainer` | `#E3F8EC` | Backgrounds for success/metric pills |
| `background` | `#F7FAF7` | App scaffold background (clean neutral, very slight green tint) |
| `surface` | `#FFFFFF` | Cards, sheets, dialogs, app bar |
| `surfaceVariant` | `#EDF2EE` | Input fills, skeleton base, dividers backgrounds |
| `outline` | `#C7D2CA` | Borders, input outlines |
| `onSurface` | `#12201A` | Primary text |
| `onSurfaceMuted` | `#5B6B62` | Secondary text, captions |
| `error` | `#B3261E` | Errors, destructive actions |
| `errorContainer` | `#FCE8E6` | Error banners |
| `warning` | `#A15C00` | Warnings, stock-low, pending review |
| `warningContainer` | `#FFF1DC` | Warning pill background |
| `info` | `#1F5FA8` | Informational states |
| `delivery` | `#7B5E00` | Order status `out_for_delivery` accent |
| `scrim` | `rgba(8,28,21,0.45)` | Modal barriers |

**Rules**
- No gradients, no glassmorphism, no loud shadows, no decorative illustration clutter.
- Accent bright leaf green is an accent — **not** a primary button fill.
- Dark mode: optional phase 2. If added, use Material tonal dark surfaces with the same semantic mapping.
- Error/premium/locked states use semantic colors only; never recolor brand green to red.

### 3.2 Typography

Use Flutter default Material font (`Roboto`). If a custom font is added later, it must support Uzbek Latin (`o'`, `g'`, `ʻ`).

| Style | Size / Weight | Usage |
|---|---|---|
| `displaySmall` (hero kcal) | 34 / 700, tabular numerals | Remaining kcal, hero metrics |
| `headlineSmall` | 24 / 700 | Screen titles inside content |
| `titleLarge` | 20 / 600 | Section/card titles, dish name on detail |
| `titleMedium` | 16 / 600 | List item titles, app bar title |
| `bodyLarge` | 16 / 400 | Primary body text |
| `bodyMedium` | 14 / 400 | Secondary body text |
| `labelLarge` | 14 / 600 | Buttons, chips, nav labels |
| `labelMedium` | 12 / 500 | Badges, status pills, hints |
| `caption` | 12 / 400, muted | Captions, timestamps, helper text |

- Line height 1.3–1.5; support text scaling up to 1.3× without clipping.
- Use `FontFeature.tabularFigures()` for calories, macros, weights, prices, dates.

### 3.3 Spacing, shape, elevation

- **Spacing scale (dp):** 4, 8, 12, 16, 24, 32, 48. Default screen horizontal padding **16**. Gaps between cards **12**. Section spacing **24**.
- **Corner radius:** inputs/buttons/chips **12**, cards **16**, bottom sheets/dialogs **20**, pills/badges **999**.
- **Elevation:** Material 3 tonal elevation. Cards use `surface` + 1dp `outline` border, or elevation 1 max. Avoid drop shadows > 2dp. App bar flat with 1px bottom divider only when content scrolls under.
- **Touch targets:** min **48×48 dp**. List rows min 56 dp.
- **Bottom safe area:** respect system insets; bottom nav + FAB never overlap content.

### 3.4 Iconography

- Use **Material Symbols Rounded** (outlined default, filled for active nav). Consistent 24dp size, 20dp in dense list trailing.
- Core icon mapping:
  - Home/Dashboard: `home`, Diary: `restaurant_menu`, Plan: `auto_awesome`, Search/DB: `search`, Marketplace: `storefront`, Profile: `person`
  - Water: `water_drop`, Weight: `monitor_weight`, Streak: `local_fire_department`, Grocery: `shopping_cart`, Premium: `workspace_premium`
  - Photo AI (`photo_camera`) is **deferred** — do not use it in navigation or Home actions.
  - Orders: `receipt_long`, Kitchen: `kitchen`, Delivery: `delivery_dining`, Dietitian: `medical_services`, B2B: `business`, Admin: `admin_panel_settings`
  - Error: `error_outline`, Empty: contextual (`inbox`, `search_off`, `restaurant`), Locked: `lock`

### 3.5 Imagery

- Dish photos: 16:9 or 1:1 rounded 16, `BoxFit.cover`, neutral `surfaceVariant` placeholder with food icon when missing/broken.
- Never rely on color alone for status; pair with icon + Uzbek label.

---

## 4. Global layout & navigation

### 4.1 Adaptive shell

- **Phone portrait** is the primary target. Use `Scaffold` + Material 3 `NavigationBar` (3–5 destinations) for B2C.
- **Tablet/landscape** (≥ 600dp): `NavigationRail` with the same destinations, content max width 720dp centered for forms; dashboards may use 2-column layout.
- Keep bottom nav visible only on top-level tabs; pushed detail screens use back arrow.

### 4.2 Role-based routing

After login, route by role and render only that role's shell:

| Role | Bottom/Rail destinations |
|---|---|
| `user` (B2C) | **Bosh sahifa** · **Kundalik** · **Reja** · **Profil**. `Bozor` is a pinned Home quick-action + pushed route. Use a standard 4-destination `NavigationBar`; no raised center FAB and no camera icon. |
| `kitchen` | **Buyurtmalar** · **Menyu** · **Hisobot** · **Profil** |
| `dietitian` | **Mijozlar** · **Konsultatsiyalar** · **Profil** |
| `b2b` | **Xodimlar** · **Ommaviy buyurtma** · **Tarix** · **Profil** |
| `admin` | **Tahlil** · **Taomlar** · **Hamkorlar** · **Sozlamalar** |

- B2C secondary destinations (Dishes DB, Grocery list, Premium, Orders, Dietitians) are pushed routes or in-tab segments, reachable from Home/Profile — not extra bottom tabs.
- AI photo analysis is deferred and must not be exposed as a navigation destination or Home action in the current build.
- Admin/desktop-heavy tables: horizontal scroll + CSV export button; on phone use summary cards + drill-down, never cramped multi-column tables.

### 4.3 Standard screen anatomy

```
┌─────────────────────────────────────┐
│ [←]  Sarlavha                [action]│  TopAppBar (surface, height 56)
├─────────────────────────────────────┤
│  scrollable content, padding 16      │
│  ...                                 │
│                                      │
├─────────────────────────────────────┤
│  [primary FilledButton]              │  sticky bottom CTA (optional)
├─────────────────────────────────────┤
│  🏠   🍽   ✨   🏪   👤              │  NavigationBar (top-level only)
└─────────────────────────────────────┘
```

- TopAppBar title = `titleMedium`, left back arrow on pushed routes, max 1 trailing action unless overflow menu is used.
- Sticky bottom CTA sits above safe area with 16dp padding and `surface` background; disabled until form valid.
- Forms: label above or Material filled/outlined text field, 12dp gap, error text directly below field, primary submit at bottom.

---

## 5. Shared components

### 5.1 Metric tiles
- Card with label (`labelMedium`, muted), value (`titleLarge`/hero numeric), unit in smaller muted text (`kcal`, `g`, `ml`, `kg`, `sm`), optional delta pill (accent container for positive, warning for negative).
- Examples: `1 850 / 2 200 kcal`, `Oqsil 96 / 120 g`, `Suv 1 250 / 2 800 ml`.

### 5.2 Macro progress
- Three slim linear progress bars (8dp, rounded) for **Oqsil** (P), **Yog'** (F), **Uglevod** (C), each labeled with `gram / target gram`.
- Progress colors: kcal → primary; protein → `#2D6A4F`; fat → `#7A6A2F` muted olive; carbs → `#52B788` accent. Over-target: bar fills to 100% and value text shows warning color, never red unless error.
- Always show numeric pair, never bar-only.

### 5.3 Meal slot chips
- Uzbek labels: **Nonushta**, **Tushlik**, **Kechki ovqat**, **Tamaddi** (map backend `breakfast/lunch/dinner/snack`; keep enum in code, localize label).
- Use `SegmentedButton` or horizontal `ChoiceChip` row; active = `primaryContainer` with `onPrimaryContainer`.

### 5.4 Status pills (orders)
| Backend status | Uzbek label | Color treatment |
|---|---|---|
| `pending` | Kutilmoqda | warningContainer / warning |
| `confirmed` | Tasdiqlandi | `#E8F0FE` / info |
| `preparing` | Tayyorlanmoqda | primaryContainer / onPrimaryContainer |
| `ready` | Tayyor | accentContainer / secondary |
| `out_for_delivery` | Yetkazilmoqda | `#FFF1DC` / delivery |
| `delivered` | Yetkazildi | accentContainer / secondary |
| `cancelled` | Bekor qilindi | `#F1F1F1` / muted |
| `rejected` | Rad etildi | errorContainer / error |

- Pills: radius 999, height 28, icon 14dp + `labelMedium`.

### 5.5 Dish / menu item card
- Row: 72×72 thumbnail (radius 12) · title (1–2 lines) · meta line `250 g · 420 kcal · 24 000 so'm` · trailing `+` or favorite/chevron.
- Second line optional macro chips `O 24g · Y 14g · U 48g`.
- Verified dietitian badge: small accent check pill `Tasdiqlangan`.
- Missing required macro/weight in kitchen menu editor blocks save and shows inline errors.

### 5.6 Quantity / portion controls
- Gram slider (step 5 g, min 10, max 1000) with numeric field and preset chips `0.5x`, `1x`, `1.5x`.
- At least one preset shows actual grams next to multiplier.
- Live-updating kcal/macros preview directly above sticky save CTA.

### 5.7 Forms & validation
- Validate on blur/submit; inline Uzbek error text. Never show raw backend stack traces.
- Money fields accept integer so'm only (digits, no decimals), display formatted preview.
- Phone input with `+998` prefix mask; OTP 6-digit field.
- Invite code input uppercase; inline invalid/limit messages.

### 5.8 Feedback
- `SnackBar` for transient success/failure, 3–4s, positioned above bottom nav/CTA.
- Pull-to-refresh on list/dashboard screens.
- Confirmation `AlertDialog` for destructive/irreversible actions (cancel order, revoke consent, archive dish, cancel subscription).
- Skeletons: shimmerless neutral `surfaceVariant` blocks (or subtle pulse) matching final layout. No spinners replacing whole pages.
- Empty state: 48dp icon in circle, title, 1-line explanation, one primary action.
- Inline error card with retry button; full-page only when nothing can render.

### 5.9 Error handling (mandatory)
Map backend errors centrally in the repository/controller layer:
| Condition | UX |
|---|---|
| `401` | Clear session, redirect to **Kirish** login with message `Sessiya muddati tugadi. Qayta kiring.` |
| `403` with code `PREMIUM_REQUIRED` | Open **Premium paywall** bottom sheet/full screen with benefits + `39 000 so'm/oy` and upgrade CTA (copy from platform settings if available) |
| `403` with code `FORBIDDEN_ROLE` | **Ruxsat yo'q** screen with role explanation + `Bosh sahifaga qaytish` |
| Error code `INVITE_REQUIRED` | **Yopiq beta** invite code screen (Urganch pilot) with code field + waitlist link |
| `404` | `Ma'lumot topilmadi` empty state with back |
| Network/timeout | `Internet aloqasi yo'q. Qayta urinib ko'ring.` with Retry |
| `422/400` validation | Inline field errors where possible, otherwise snackbar with server Uzbek message if safe |

---

## 6. Screen map & wireframes

> Wireframes are low-fidelity layout intent. All text shown is Uzbek Latin. Keep copy short and action-oriented.

### 6.1 Splash / auth gate
- Check stored session → route by role; otherwise show branded splash (logo mark + name + tagline on `background`).

### 6.2 Kirish (Login) & Ro'yxatdan o'tish (Register)

```
┌─────────────────────────────────────┐
│              🌿 Nutri AI             │
│    Sog'lom hayot — aqlli tanlov     │
│                                      │
│  ( Email yoki telefon )              │
│  [___________________________]       │
│  [ Parol                     ]       │
│                                      │
│  [        Kirish         ]  Filled   │
│         Parolni unutdingizmi?        │
│  ──────── yoki ────────              │
│  [ Telefon orqali kod olish ]        │
│                                      │
│  Hisobingiz yo'qmi? Ro'yxatdan o'tish│
└─────────────────────────────────────┘
```
- Register: name, email/phone, password, optional invite code (shown prominently when pilot gate active), consent to terms.
- OTP flow: phone → 6-digit code screen with resend timer; dev mode may display hint from backend response.
- Login error: inline banner, not dialog.

### 6.3 Onboarding — bosqichma-bosqich (biometric profile)
- `Stepper`-like multi-step with progress indicator `1/5`, back allowed, single question group per step, sticky `Davom etish`.
- Steps:
  1. **Asosiy:** yosh, jins (`Erkak` / `Ayol`), bo'y (`sm`), joriy vazn (`kg`).
  2. **Maqsad:** maqsad vazn (`kg`), maqsad (`Ozish` / `Saqlash` / `Mushak yig'ish`), faollik darajasi (5 levels with plain Uzbek descriptions).
  3. **Ovqatlanish:** kunlik ovqatlanishlar soni (2–5), parhez cheklovlari/allergiyalar (multi-select chips: `Gluten`, `Laktoza`, `Yong'oq`, `Tuxum`, `Baliq`, `Vegetarian`), yoqtirmaydigan mahsulotlar (free chips/input).
  4. **Odatlar:** uyda pishirish (`Har kuni` / `Ba'zan` / `Kamdan-kam`), buyurtma berish (`Tez-tez` / `Haftada` / `Kam`), budjet (`Tejamkor` / `O'rtacha` / `Qulay`).
  5. **Oila:** xonadon a'zolari soni (optional stepper 1–10).
- Result screen: calculated BMR/TDEE, daily kcal, macros (O/Y/U g), water (ml) in metric tiles, each with edit icon; `Qo'lda tahrirlash` opens form; save `Rejamni boshlash`.

### 6.4 Bosh sahifa (Home dashboard)

```
┌─────────────────────────────────────┐
│ Salom, Dilnoza 🌿            🔔      │
│ Bugun, 19 dekabr                     │
├─────────────────────────────────────┤
│ ┌─────────────────────────────────┐ │
│ │ Qolgan kaloriya                  │ │
│ │ 1 350 kcal          [1 850/2200] │ │
│ │ ▓▓▓▓▓▓▓▓░░░░░░  kcal progress    │ │
│ │ Oqsil   ▓▓▓░░ 96/120 g           │ │
│ │ Yog'    ▓▓▓░░ 52/73 g            │ │
│ │ Uglevod ▓▓▓░░ 210/275 g          │ │
│ └─────────────────────────────────┘ │
│ [ + Ovqat qo'shish ] [ 🏪 Bozor ]    │
│ ┌─────────┐ ┌─────────┐ ┌────────┐  │
│ │ Suv     │ │ Vazn    │ │ Seriya │  │
│ │ 1 250ml │ │ 72.4 kg │ │ 5 kun  │  │
│ │ +250ml  │ │ + qayd  │ │ 🔥     │  │
│ └─────────┘ └─────────┘ └────────┘  │
│ Bugungi reja                Barchasi│
│ • Nonushta · Sutli bo'tqa     320   │
│   [✓ Rejadagidek yedim]             │
│ • Tushlik · Osh                680   │
│ ...                                  │
│ Oxirgi qo'shilganlar         Barchasi│
│ • Osh 250g · 620 kcal  [Qayta +]     │
├─────────────────────────────────────┤
│  🏠         🍽         ✨         👤   │
│ Bosh     Kundalik     Reja      Profil │
└─────────────────────────────────────┘
```
- Bottom navigation has four top-level tabs and **no raised center camera/FAB**. Meal logging starts from the Home/Diary `+` actions and quick-add sheets.
- Water: +250 ml quick button, long-press/custom amount sheet.
- Weight: shows latest weight and trend chip; tap opens quick add sheet.
- Streak card: flame icon + days; 0 days = neutral copy `Bugun seriyani boshlang`. Missing a day never shows a punitive red state; offer `Bugun davom eting`.
- Optional daily quality score (0–100, derived from macro/plan adherence and only if the contract exposes it): small badge inside the calories card with a one-line explanation sheet. Never replace remaining kcal as the hero number.
- Plan preview: today's meal plan items with one-tap **"Rejadagidek yedim"** action writing to diary.
- If no plan: compact CTA card `7 kunlik AI reja tuzing` → plan tab.
- Recent meals strip (last 3 entries) below plan preview for fast re-log of favorites.

### 6.5 Kundalik (Daily diary / calorie tracker)

```
┌─────────────────────────────────────┐
│ [←]  Kundalik        [📅 19 dek] [☰]│
├─────────────────────────────────────┤
│ 1 850 / 2 200 kcal    Qolgan 350    │
│ [Oqsil] [Yog'] [Uglevod] progress   │
│                                      │
│ Nonushta                  320 kcal +│
│  • Sutli bo'tqa  250g  180 kcal  ⋮  │
│  • Tuxum         55g    78 kcal  ⋮  │
│ + Taom qo'shish                      │
│                                      │
│ Tushlik                   680 kcal +│
│ ...                                  │
│ Tamaddi                   220 kcal +│
├─────────────────────────────────────┤
│ [          + Tez qo'shish          ] │
└─────────────────────────────────────┘
```
- Meal sections by slot, `+` adds to that slot.
- Quick add sheet: search Uzbek dish DB + gram slider + `0.5x/1x/1.5x` + macros preview + custom kcal/macro manual tab.
- Favorites/recent chips at top of search sheet.
- Entry menu (`⋮`): edit grams, delete (with undo snackbar or confirm).
- Calendar icon opens history: month calendar + list per day; charts tab for weekly/monthly kcal/macros/weight adherence.
- Orders auto-logged on `delivered` appear with source badge `Buyurtma` and editable/removable note.

### 6.6 Taom qidirish / O'zbek taomlari bazasi

```
┌─────────────────────────────────────┐
│ [←]  Taomlar bazasi                  │
│ [ 🔍 osh, palov, sho'rva...        ] │
│ [Barchasi][Asosiy][Salat][Ichimlik]  │
├─────────────────────────────────────┤
│ [img] Osh (Palov)             ✓      │
│       250 g · 620 kcal · 26 000 so'm │
│       O 28g · Y 24g · U 68g          │
│ [img] Sho'rva                        │
│       300 g · 180 kcal               │
└─────────────────────────────────────┘
```
- Search must visibly tolerate apostrophe variants (`shorva` finds `sho'rva`).
- Category chips horizontally scrollable; filters sheet for allergens/tags/verified/category.
- Detail screen: hero image, name + aliases, verified badge, serving selector (`porsiya`, `kosa`, `dona`, `bo'lak`, `ml`) converted to grams, per-100g and per-portion nutrition table, ingredients with grams, preparation steps, allergens, tags (mavsumiylik/mahalliy), approximate price in so'm, variants toggle (`Uy` / `Restoran`), actions: **Kundalikka qo'shish**, **Sevimlilarga**.
- Custom recipes (user): create/edit dish with ingredient list + grams, live auto calculation of per-100g and per-serving kcal/macros, save.

### 6.7 Reja (Shaxsiy AI reja / meal plans)

```
┌─────────────────────────────────────┐
│ Reja                    [7 kun ▾] [+ ]│
│ 19–25 dekabr · 2 150 kcal/kun        │
│ Kunlik: 2 100 / 2 150 kcal ✓         │
├─────────────────────────────────────┤
│ ┌ Nonushta ──────────────────── 🔄 ┐ │
│ │ Sutli bo'tqa · 280 g · 310 kcal  │ │
│ │ O 14g · Y 9g · U 44g             │ │
│ │ [🏠 Uyda]  [🔄 Almashtirish]      │ │
│ └──────────────────────────────────┘ │
│ ┌ Tushlik ───────────────────── 🔄 ┐ │
│ │ Osh · 240 g · 600 kcal           │ │
│ │ [🏪 Oshxonadan] [🔄 Almashtirish] │ │
│ └──────────────────────────────────┘ │
│ ...                                  │
│ [ 🛒 Xarid ro'yxati ] [ 🗓 7 kun ]   │
└─────────────────────────────────────┘
```
- Plan generator entry: sheet/screen for days (1 / 7), preferences (budget, cooking vs ordering), autoscale note `±5% aniqlik`.
- Day selector: horizontal date chips (Kun 1 … Kun 7) or day pager.
- Per-item actions:
  - **Almashtirish** → bottom sheet with compliant alternatives (kcal within ±10% / day rebalance) + `Tasodifiy almashtirish`.
  - **Uyda pishirish / Oshxonadan buyurtma** segmented toggle. Switching to order shows partner menu matches/price; switching to home shows recipe ingredients in grams.
  - **Regenerate day** icon in header (confirm if manual edits exist).
- Card shows live day total vs target and tolerance chip (`±5% ichida ✓`).
- 7-day plans, unlimited swaps, grocery list, family scaling are Premium-gated: on `PREMIUM_REQUIRED` open paywall. Mock mode still previews locked UI clearly.
- **Xarid ro'yxati**: grouped/unique ingredient list with quantities in `g`/`kg`/`ml`/`dona` (e.g., `Go'sht 1,2 kg`), checkboxes persisted, progress `8/14 olindi`, family size stepper `Oila uchun (×2, ×3...)` rescaling quantities.
- Day/plan shows home vs order badge on each item; total approximate price in so'm for order items.

### 6.8 AI foto tahlili (Photo analysis) — DEFERRED

> **Not in current scope (19 Dec 2026).** Do not add camera entry points, `Foto AI` navigation items, onboarding prompts, Home quick actions, or paywall claims for photo calorie tracking in the current build. Keep the spec below as a future reference only; meal logging uses search, manual entry, plan check-off, and recents/favorites.

1. **Capture/upload:** outlined camera card + `Galereyadan tanlash`; show MIME/size validation error in Uzbek; optional note.
2. **Analyzing:** skeleton with progress text `Rasm tahlil qilinmoqda...` (never fake instant success; mock driver still returns prediction).
3. **Mandatory review screen (editable before save):**
```
┌─────────────────────────────────────┐
│ [←]  Foto tahlili                    │
│ [          image preview          ]  │
│ Aniqlangan: Osh (Palov)   86% ishonch│
│ [ Boshqa taom tanlash ▾ ]            │
│ Vazn: ───●────── 250 g   [0.5x][1x]  │
│ 620 kcal · O 28g · Y 24g · U 68g     │
│ Qo'shimchalar:                       │
│ [ ] Qo'shimcha yog'  [x] Non  [ ] Salat│
│ Kunlik ovqat: [Nonushta][Tushlik]... │
│ [  Saqlash  ]                        │
└─────────────────────────────────────┘
```
- Additions toggle updates kcal/macros live.
- Saving sends both initial prediction and user-corrected final values so admin can compute correction rate.
- **Failure safety:** if the network/AI call fails or times out, keep the captured image and show inline retry (`Qayta urinish`) plus `Qo'lda kiritish`; never delete the draft or silently return to an empty screen.
- **Portion-first correction:** weight slider and `0.5x/1x/1.5x` presets are always visible on the review screen (top competitor complaint: no serving-size control). Show estimate confidence + a short `AI bahosi, tahrirlashingiz mumkin` note.
- **Local dish fallback:** if recognition confidence is low, show top 3 Uzbek candidate dishes (e.g., `Osh`, `Lag'mon`, `Sho'rva`) as selectable rows instead of a single wrong guess.
- Premium-gated with quota hint; 402 opens paywall.

### 6.9 Bozor (Marketplace / partner kitchens)

```
┌─────────────────────────────────────┐
│ [←]  Bozor · Urganch          🛒(2) │
│ [🔍 Taom yoki oshxona...]            │
│ [Mos makro] [Narx] [Vaqt] [Reyting]  │
│ Filtrlar: kcal ___-___  Oqsil ___+   │
│ [Barcha oshxonalar ▾]                │
├─────────────────────────────────────┤
│ ┌ Oshxona nomi           ⭐ 4.8 ┐   │
│ │ Urganch · 25–35 daq · Yetkazish │   │
│ │ [img] Osh (Palov) 250 g          │   │
│ │ 620 kcal · O 28 · Y 24 · U 68    │   │
│ │ 26 000 so'm      Qoldi: 12  [+]  │   │
│ └──────────────────────────────────┘ │
└─────────────────────────────────────┘
```
- Filter chips open `ModalBottomSheet`: kcal range, min protein, diet tag/goal, exclude allergens, price range, delivery time, rating, and **"Bugungi qolgan makrolarimga mos"** (needs remaining macros from dashboard; computes fit).
- Menu item required fields always shown: exact weight `g`, kcal, O/Y/U, ingredients (detail sheet), allergens, price `so'm`, remaining daily stock. Show `Budjetga mos` chip when applicable.
- Detail bottom sheet: image, full macros, ingredients list, allergens, kitchen info/rating, qty stepper, `Savatga qo'shish`.
- Cart: line items with qty steppers, subtotal so'm, `Rasmiylashtirish` CTA.
- **Checkout:** address, Urganch delivery zone dropdown (fee shown in so'm), delivery window segmented (`ASAP` / `Tushlik` / `Kechki ovqat`), comment, payment method (Click, Payme, Uzcard, Humo, `Olishda to'lash`), price summary `Mahsulotlar + Yetkazish = Jami` (integer so'm), `Buyurtmani tasdiqlash`.
- Confirmation screen/snackbar with order ID; no silent failures.
- **Plan-to-order bridge:** from plan item, `Buyurtma qilish` opens kitchen menu sheet matching the planned dish and highlights items within ±10% kcal; **haftalik meal-box** flow lets user select multiple days and add bundled items to cart.

### 6.10 Buyurtmalar (Orders)
- List tabs/filters: `Faol`, `Yetkazilgan`, `Bekor qilingan`.
- Order card: kitchen, date/time, status pill, item summary, total so'm, chevron.
- Detail: visual vertical timeline `pending → confirmed → preparing → ready → out_for_delivery → delivered` with timestamps, items with exact snapshot weight/macros/price, delivery address/zone/window, payment method/status, totals including delivery.
- Actions: `Bekor qilish` (while allowed, confirm dialog), `Muammo haqida` support/note.
- After `delivered`: banner if auto-logged to diary `Kundalikka avtomatik qo'shildi` with `Tahrirlash` link; review card: 1–5 stars + checkbox **"Porsiya aniqligi: vazn va sifat yorliqdagiga mos keldi"** + optional comment; submit only once.
- Refresh status manually + poll on active orders; pull-to-refresh.

### 6.11 Premium / Obuna
- Paywall screen/sheet: hero `Nutri AI Premium`, price from settings (`39 000 so'm/oy` default), feature list with check icons (7 kunlik AI rejalar, cheksiz almashtirish, AI foto tahlili kvotasi, aqlli xarid ro'yxati, oila rejimi, kengaytirilgan grafiklar), `Premiumga o'tish` CTA, `Keyinroq` text button.
- Payment method selector (mock completes cleanly); success state updates profile badge `Premium`.
- Manage subscription in Profile: status, renewal date, price, `Obunani bekor qilish` (confirm dialog).
- Never hide the entry point; show lock icon or Premium badge on gated features so value is discoverable.

### 6.12 Profil (Profile) & settings
- Header: name, email/phone, role badge, Premium badge if active.
- Sections (B2C): Bio ma'lumotlar (view/edit targets), Vazn tarixi (list + add), Obuna, Dietologlar, Shaxsiy retseptlar, Til (`O'zbekcha` — English shown as `Tez orada` disabled), Chiqish.
- Dietitian list: cards with photo/initials, specialty, bio, price `so'm/konsultatsiya`; **consent checkbox** required before booking: `Biometrik va kundalik ma'lumotlarimni dietolog bilan ulashishga roziman`; booking sheet with date/time slot; list of consultations with status.
- Consent management: list active consents with `Bekor qilish` (revoke) and confirm dialog.
- Target edit form shows auto-calculated values and allows manual override with sane ranges; warning when below safe minimum (e.g., < 1200 kcal).

### 6.13 Dietitian portal (role `dietitian`)
- **Mijozlar:** only clients with active consent; client card shows goal, targets, adherence %, latest weight, diary snippet. Withdraw/denied access represented as empty state `Rozilik berilgan mijozlar yo'q`.
- Client detail: tabs `Ko'rsatkichlar` (kcal/macro adherence, weight chart), `Kundalik` (read-only), `Rejalar`. `Shaxsiy reja yuborish` form: title + days/meals or structured plan items using Uzbek dishes; sends directly to client active schedule; success snackbar.
- **Konsultatsiyalar:** upcoming/completed list, complete/cancel actions.
- Pricing/profile managed in Profile.

### 6.14 Kitchen portal (role `kitchen`)
- **Buyurtmalar:** today queue with tabs `Yangi`, `Tayyorlanmoqda`, `Tayyor`, `Yetkazilmoqda`, `Tarix`; order card shows items/qty, delivery window, customer allergens warning badge. Actions: `Qabul qilish` (`confirmed`), `Rad etish` (reason dialog → `rejected`), then step buttons `Tayyorlashni boshlash` (`preparing`) → `Tayyor` (`ready`) → `Yetkazishga topshirish` (`out_for_delivery`) → `Yetkazildi` (`delivered`) for mock/dev testing where kitchen drives status.
- **Packing label:** preview screen formatted for print/share: kitchen name, order #, customer, delivery window, each item name + **exact grams**, kcal, O/Y/U, **allergens** in a highlighted box, address/zone, barcode/QR optional. Button `Ulashish / Chop etish`.
- **Menyu:** list of standardized menu items with status chips (stock, active/archived); `+ Yangi taom`. Editor fields mandatory: name, weight `g`, kcal, protein `g`, fat `g`, carbs `g`, ingredients list, allergens multi-select, photo, price `so'm` (integer), daily stock qty, active toggle, optional `Bazadan nusxalash` (clone macros from canonical dish). **Publish/save disabled with inline errors when any mandatory nutrition/weight field missing.**
- **Hisobot:** date range picker, totals: completed orders, gross `so'm`, platform commission `%`/`so'm`, net payout `so'm`; per-order table/list with immutable breakdown; date-range summary cards.
- Kitchen profile: name, description, Urganch address, delivery zones multi-select, open hours, prep minutes, approval status banner (pending/suspended info only, no edit of status).

### 6.15 B2B portal (role `b2b`)
- **Xodimlar:** org header (seats used/total, budget per member so'm), member list with name/email/monthly budget so'm/active; add/edit/remove member (remove confirm).
- **Ommaviy buyurtma:** choose partner kitchen + menu item, qty, delivery date, recurrence (`Bir marta`, `Har kuni`, `Har hafta`); cost preview `qty × price = total so'm` and budget warning if exceeding; place order. Schedule list with status.
- **Tarix:** monthly order history grouped by month; `CSV hisob-faktura yuklab olish` action (share/save file) with clear loading/success.

### 6.16 Admin panel (role `admin`)
- **Tahlil:** KPI grid (registered users, MAU, active Premium, MRR with breakdown: obunalar / komissiya / B2B / konsultatsiyalar, completed orders, GMV, average order value), retention cohorts table D7/D30/M1–M3, plan adherence %, portion accuracy by partner. (AI photo correction rate is hidden while photo analysis is deferred.) Charts simple and clean (line/bar, brand palette, grid light).
- **Taomlar:** canonical Uzbek dish console. List with search/status filter; `+ Taom`; editor fields: name_uz, aliases, category, prep minutes, per-100g kcal/protein/fat/carbs/fiber, allergens, tags (local/seasonal), price so'm, image, serving units (name + grams), ingredients+grams, instructions steps, variants (home/restaurant fat/meat), `verified_by_dietitian` toggle, approve/archive. CSV/JSON import/export buttons with result summary; moderation queue for user/kitchen submissions.
- **Hamkorlar:** kitchens list with status; approve/suspend actions (confirm for suspend); commission rate editor in percent with bps preview (default range 12–15%, warn outside); audit menu items with suspicious macros (flagged list, quick inspect). Delivery zones CRUD for Urganch (name, delivery fee so'm, active).
- **Sozlamalar:** premium price so'm (integer, default `39 000`), default commission bps, pilot invite gate toggle (`Yopiq beta` on/off), invite codes list/create (code, max uses, used count, city, active), subscriptions/consultations/B2B overview.
- Destructive admin actions always confirm; show exact numeric consequences.

---

## 7. Copy & localization rules

- All user-visible strings go through Flutter gen-l10n (`app_uz.arb` default, `app_en.arb` skeleton optional; no hardcoded strings in widgets). Keys snake_case grouped by screen (`login_title`, `home_remaining_kcal`, …).
- Uzbek Latin only. Examples of standard terms:
  - Actions: `Kirish`, `Ro'yxatdan o'tish`, `Davom etish`, `Saqlash`, `Bekor qilish`, `Tasdiqlash`, `O'chirish`, `Tahrirlash`, `Qayta urinish`, `Yopish`, `Qo'shish`, `Buyurtma qilish`, `Almashtirish`, `Chiqish`.
  - Units: `kcal`, `kkal` only where spec allows; standardize UI display on `kcal`; `g`, `kg`, `ml`, `sm`.
  - Money: `39 000 so'm` using non-breaking or regular space thousands separators. Never `$`, never decimals.
- No Russian words (including placeholders and mock/seed data). No lorem ipsum.
- Error copy is helpful and non-blaming: e.g., `Ma'lumotni saqlab bo'lmadi. Qayta urinib ko'ring.`

---

## 8. Accessibility & polish checklist

- Text contrast ≥ WCAG AA: onSurface on surface/background, onPrimary on primary, onAccent on accent.
- Every icon-only button has a `tooltip` / semantic label in Uzbek.
- Color never conveys meaning alone (order status = pill text + icon; validation = error text + icon).
- Minimum touch target 48dp; do not place two primary actions adjacently.
- Respect `MediaQuery.textScaler` up to 1.3×; avoid fixed-height text containers.
- Images have semantic labels (dish name); decorative icons excluded.
- Use `RefreshIndicator` on scrollable data screens; avoid nested scroll jank.
- Test both Mock and Api repository modes; the UI must never crash or show raw JSON when backend returns `todo`/errors.

---

## 9. Flutter implementation conventions

- **Feature-first folders:** `lib/features/<feature>/{models,data,repositories?,presentation}/`, shared `lib/core/{theme,config,network,localization,widgets}/`, `lib/app/` for router/shell.
- **State:** keep it simple and consistent (e.g., ChangeNotifier/ValueNotifier or Riverpod if added) — one approach project-wide; repositories expose typed async methods and map DTOs to models.
- **Contract-first:** endpoints, query params, request/response keys, enums, and error codes come verbatim from `contracts/openapi.yaml` and `contracts/FEATURE_STATUS.md`; never invent them. Record any gaps under `contracts/FEATURE_STATUS.md` → `## Frontend Requests / Blockers`.
- **Mock/Api switching:** `AppConfig.useMockApi` (`--dart-define=USE_MOCK_API`) + feature status: use `Api*Repository` only when `USE_MOCK_API=false` **and** the feature is `BE: ready`; otherwise use `Mock*Repository` with realistic Urganch/Uzbek sample data matching the OpenAPI schemas exactly.
- **Money:** every `*_uzs` field is `int`; formatting helper `formatUzs(int)` → `39 000 so'm`. Never parse money through `double`.
- **Theme:** single `ThemeData` built from tokens above; custom semantic extension for tokens like `accent`, `success`, `warning`, `delivery`. No inline `Colors.*` except inside the theme file.
- **Icons:** Material Symbols/Rounded, no emoji as UI icons (emoji only in copy where explicitly sketched, and preferably replaced with vector icons).
- **No dead ends:** every empty/error/loading/locked state is implemented for each data screen.
- **Contract status:** when a feature's UI is built against mock, mark its `FE` column `mock`; when wired & verified against real backend, `ready`; in between `in-progress`. Only touch the `FE` column/notes.

---

## 10. Definition of done for any UI task

1. Contract checked first (`FEATURE_STATUS.md`, newest `BACKEND_CHANGELOG.md`, matching `openapi.yaml` routes/schemas).
2. Screen(s) match navigation placement, layout patterns, and component rules in this document.
3. Uzbek Latin strings in `.arb`/l10n (no hardcoded UI copy; no Russian).
4. Integer UZS formatting, metric units, correct order/macro/status enums.
5. Loading, empty, error, unauthorized, forbidden, premium, and invite-required states handled as applicable.
6. Mock and Api repositories implemented against contract; auto-switch behavior respected.
7. `contracts/FEATURE_STATUS.md` FE column updated (never BE), blockers added if any.
8. Flutter analyzer clean (`flutter analyze`) and widget/unit tests for key flows where feasible.

---

## 11. Competitor research & UX priorities (Dec 2026)

**Method & limits:** desk research from official websites, Google Play and App Store listings, and visible Apple RSS/Play review snippets (US/UZ storefronts). Web search API returned HTTP 402, so coverage is qualitative, not a statistically representative sentiment study. Ratings, prices, and listings change — re-verify before external use.

### 11.1 Snapshot

| App | Scale (observed) | Positioning | Notable features | Main complaints |
|---|---|---|---|---|
| **Cal AI** | Play: 1M+ downloads, 273K reviews; App Store 4.8 / ~380K ratings | Global photo calorie tracker, “snap a photo” | Photo/barcode/describe logging, macros, food memory, “Did I Hit My Goal?”, Daily Score, dark mode, health sync | Inaccurate estimates, no serving-size control, failed photo deletes item, streaks resetting, paywall/billing, crashes |
| **Eda AI** | Play: 1M+ downloads, 15.4K reviews; App Store 4.6 / ~36.7K ratings | Photo calorie tracker with editable AI results | Photo analysis with editable values, biometric targets, calendar history; localized UZ site; app limited to English/Russian per listing | Paywall, forced phone number, unexpected annual/recurring charges, poor support, frequent update friction |
| **YaYo** | Play: 100K+ downloads, ~1.19K reviews; App Store 4.48 / ~680 ratings | Local “AI wellness companion” | Uzbek Latin/Cyrillic + Russian, local dishes (osh, somsa, lag'mon, sho'rva, manti), label score 0–100, photo calories, receipt analyzer, AI chat, 16-muscle recovery map, sleep/steps sync, timeline, game-like retention; premium ~49 990 so'm/month after trial; local payment methods | Early-stage scale, gamification/feature sprawl can dilute focus; premium price sensitivity |
| **Nutri AI** | Pre-launch | Local nutrition + verified dish DB + meal plans + standardized-portion delivery | Canonical Uzbek dish DB, verified-dietitian data, exact-gram kitchen portions, plan-to-order bridge, grocery list/family scaling, multi-role portals | — |

### 11.2 What reviewers consistently value

- **Low-friction capture:** photo or quick search must beat manual macro entry. Speed and “less than a minute” logging drive daily habit.
- **Editable AI output:** users accept estimates when they can correct dish, portion, and additions. They reject silent wrong numbers.
- **Visible daily feedback:** remaining calories + macro bars + a simple goal/score signal (Cal AI “Did I Hit My Goal?” / Daily Score; YaYo 0–100 score) make progress legible.
- **History and continuity:** calendar archive, timeline, streaks, and charts support retention; punitive streak loss and frequent resets create churn.
- **Local relevance:** Uzbek dish names, local products, and local-language UI are a real moat; YaYo already validates demand but remains feature-broad and early.

### 11.3 What competitors get wrong (do not copy)

- **Portion ambiguity:** rating different portion sizes the same destroys trust. Always show grams and presets.
- **Data loss on failure:** deleting a failed photo entry is unacceptable. Preserve drafts and offer retry/manual entry.
- **Billing surprises:** hidden renewals, forced annual plans, and phone-number gates generate 1-star reviews. Show price, period, renewal date, cancel path before purchase in Uzbek so'm.
- **Feature sprawl over core accuracy:** chat, recovery maps, and mascots are secondary to trustworthy logging, local recognition, and clear history.
- **Punitive gamification:** red streak-loss states and guilt copy should be avoided; use neutral recovery copy.

### 11.4 Prioritized UX implications for Nutri AI (frontend phase)

| Priority | Change | Why / where |
|---|---|---|
| **P0** | Quick search, plan check-off, and recent/favorite one-tap re-log; 4-tab navigation with no camera FAB | Low-friction logging without photo capture; current scope uses search/manual/plan/recents |
| **Out of scope** | Photo calorie tracking and camera/FAB entry points | Deferred by product decision (19 Dec 2026); keep §6.8 only as future reference |
| **P0** | Uzbek Latin–only UI, apostrophe-tolerant search, local dish aliases, verified-dietitian badge | Differentiates from Eda (no Uzbek per listing) and matches YaYo’s local proof |
| **P0** | Transparent paywall & subscription terms in so'm: price, billing period, renewal date, cancel instructions; 402 handling | Directly counters Eda/Cal AI billing complaints |
| **P0** | Calendar/history, streak with neutral recovery copy, undo on delete, failure-safe drafts | Review themes show retention and trust hinges on continuity |
| **P1** | Optional daily quality/health score (0–100) with one-tap explanation of inputs | YaYo/Cal AI validate score feedback; keep remaining kcal as hero |
| **P1** | Standardized-portion confidence: exact grams/kcal/O/Y/U on every kitchen item and order snapshot | Core differentiation vs AI-only competitors |
| **P1** | Plan-to-order bridge, grocery list with family scaling, local payment methods (Click, Payme, Uzcard, Humo) | YaYo uses local payments; Nutri AI adds fulfillment |
| **P2** | Barcode/label scanner with neutral ingredient explanations and halal/diet flags | YaYo pattern; add only after core search/manual logging is solid |
| **P2** | AI chat assistant, receipt analyzer, wearable/sleep sync, richer achievements | High-cost, lower-frequency features; avoid before core accuracy/retention metrics are proven |

### 11.5 Changes applied to this guideline

- Added principles 7–8 (photo-first correction-friendly; earn trust with clarity).
- Updated B2C navigation: `Bosh sahifa · Kundalik · Foto AI (center) · Reja · Profil`, with `Bozor` pinned on Home and reachable as a pushed route.
- Updated Home wireframe: center camera action, Bozor quick action, recent re-log strip, optional daily score, non-punitive streak copy.
- Updated AI photo review rules: failure safety, portion-first correction, confidence + AI disclaimer, top-3 local fallback.
- **19 Dec 2026 scope update:** removed the center camera FAB and `Foto AI` from primary navigation; B2C nav is now `Bosh sahifa · Kundalik · Reja · Profil`. Photo-based calorie tracking is deferred and excluded from Home, Diary, onboarding, and paywall entry points.

### 11.6 Sources (accessed 19 Dec 2026)

- Cal AI — https://calai.app ; https://play.google.com/store/apps/details?id=com.viraldevelopment.calai ; https://apps.apple.com/us/app/cal-ai-calorie-tracker/id6480417616 ; Apple reviews RSS `id6480417616`.
- Eda AI — https://edaai.uz ; https://play.google.com/store/apps/details?id=com.edaai.globalmove ; https://apps.apple.com/uz/app/eda-ai-kaloriya-hisoblovchi/id6642710058 ; Apple reviews RSS `id6642710058`.
- YaYo — https://yayoai.uz/uz/calorie-counter ; https://yayoai.uz/uz/methodology ; https://play.google.com/store/apps/details?id=com.betterlife.lifepointz ; https://apps.apple.com/uz/app/id6745428126 ; Apple reviews RSS `id6745428126`.

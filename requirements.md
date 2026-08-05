# Copei Coffee — App Requirements

## 1. Overview

Copei Coffee ("Copei Coffee Robusta", est. 2020) is a Malaysian coffee/beverage
brand. This document defines requirements for a Flutter app (mobile + web,
single codebase) that lets customers order drinks for pickup, join a loyalty
program, and pay online.

- **Market**: Malaysia (currency: MYR / RM; payment rails: FPX, local
  e-wallets).
- **Platforms**: iOS, Android, and Web (Flutter Web), from one codebase.
- **Outlets**: Single outlet for now. Data model should still key
  orders/menu items by an `outletId` so a second outlet can be added later
  without a schema rewrite, but no outlet-picker UI is needed for v1.
- **Primary user**: Customer ordering drinks for self-pickup.
- **Secondary user**: Outlet staff / admin fulfilling orders and managing
  menu, promotions, and loyalty config via an admin panel (in scope — see
  3.9).

## 2. User Roles

| Role | Description |
|---|---|
| Guest | Can browse menu, outlet info, **and place/pay for orders** without an account. Guest orders do not earn stamp points and cannot redeem member vouchers. |
| Customer | Registered user; orders, earns/redeems stamps, holds vouchers. |
| Outlet Staff | Views incoming orders for their outlet, marks them ready/completed. |
| Admin | Manages menu, pricing, outlets, promotions, membership rules, and views reporting across outlets. |

## 3. Feature Requirements

### 3.1 Authentication & Onboarding
- **Login is optional for ordering, required for loyalty.** Users can
  browse the menu and complete a full order + payment as a guest — no
  account needed. An account is only required to enroll in the Copei
  Coffee Club and accumulate/redeem stamp points and member vouchers.
- Guest checkout still collects a name and phone number (for pickup
  identification and for matching a same-day signup during the 1-hour
  conversion window below) but does not create a `Members` record. Order
  status is tracked in-app only (see 3.6) — no SMS.
- Sign up via phone number (OTP) and/or email + password; optional social
  login (Google/Apple) for lower friction.
- On successful registration: automatic Copei Coffee Club enrollment (see
  3.3) and immediate issuance of Welcome Rewards (see 3.4).
- **Prompt to log in/sign up is shown at key moments** rather than gating
  the flow: on app launch (skippable), and at checkout with messaging like
  "Sign in to earn stamp points on this order" — so guests aren't blocked
  but are nudged to convert.
- **Guest → member conversion**: if a guest places an order and then
  creates an account **within 1 hour** of that order, the order
  retroactively earns stamps (matched by phone number and/or device/
  session ID captured at checkout). Orders claimed after the 1-hour window
  do not earn stamps. This requires the `Orders` tab to record a
  `guestPhone`/session identifier and order timestamp so the claim logic
  can match and backfill the `Members` stamp balance on signup.
- Profile: name, phone, email, date of birth (for birthday rewards, if
  desired), preferred outlet, saved payment methods.
- Password reset / OTP re-verification flow.

### 3.2 Menu Browsing & Customization
- Menu organized by category, matching the current physical menu board:
  - **Latte** (Latte, Latte Gula Anau, Jazmin Razmin, plus Latte Selections:
    Butterscotch, Salted Caramel, Coconut, Hazelnut, Roasted Almond, Vanilla,
    Akasia Honey)
  - **Hiyodori Matcha** (Matcha Latte, Matcha Blueberry, Matcha Banana,
    Matcha Coffee, plus Matcha Range: Salted Caramel, Coconut, Peach,
    Vanilla)
  - **Mocktail** (Citrus Coffee, Yuzu Coffee, Peach Coffee, Florist Black)
  - **Chocolate** (Chocolate, Black Forest, Monkey Business, plus
    Selections: Coconut, Hazelnut, Vanilla)
  - **Favourite** (White Coffee, Spanish Latte, plus flavor add-ons: Black,
    Salted Karamella, Nut After, Coconut, Mocha, Roasted Almond)
  - **Tea & Soda** (Iced Peach Tea, Iced Grenadine Tea, Iced Yuzu Tea, Iced
    Jasmine Tea, Blue Curaçao, Grenadine Soda, Yuzu Soda)
- Per-item customization where applicable: Hot/Iced, extra shot (+RM3),
  syrup add-on (+RM2), sugar/ice level if offered in-store.
- Each item shows price per variant (hot/iced differ), description,
  best-seller/recommended badges (as shown on the physical menu), and
  allergen/caffeine info if available.
- Menu content (items, prices, availability, badges) should be manageable
  without an app release (remote config / admin-editable), since prices and
  seasonal items change.

### 3.3 Copei Coffee Club Membership
- Automatic enrollment for every registered user — no separate signup step.
- Membership home screen: current stamp count, active vouchers, tier (if
  tiers are introduced later), and membership QR/barcode for in-store
  scanning if staff need to verify identity at pickup.
- Referral program (optional/future): invite-a-friend rewards.

### 3.4 Welcome Rewards
- New users automatically receive a **Buy 1 Free 1** voucher immediately
  upon successful registration.
- Default validity: **30 days** from issuance — configurable by admin via
  `LoyaltyConfig`/`Vouchers`, not hardcoded.
- Voucher terms surfaced clearly to the user (which items it applies to,
  expiry, min. spend if any).

### 3.5 Copei Stamp Points & Rewards Redemption
- **Requires login.** Only orders placed while signed in accrue stamps;
  guest orders never do (see 3.1).
- Users earn stamp points per currency unit spent (e.g., RM1 = 1 stamp) via
  the app — earn rate must be admin-configurable.
- Stamps accumulate automatically on completed/paid orders.
- Rewards catalog: redeemable free drinks and limited-time vouchers, each
  with a stamp cost, validity window, and eligible items.
- Redemption flow: user selects reward → stamps deducted → voucher
  generated → applied at checkout or redeemed in-store via code/QR.
- Transaction history: view how stamps were earned/spent, with dates and
  order references.
- Redeemed rewards/vouchers default to **30 days** validity from
  redemption — configurable per reward in the `Rewards` tab, and clearly
  shown to the user (stamp points themselves do not expire unless a policy
  is set later).

### 3.6 Mobile Ordering (Pickup)
- **No login required to order.** Guests and logged-in users share the same
  ordering flow; the only differences are (a) guests can't apply
  stamp-redeemed rewards or accrue stamps, and (b) guests re-enter name/
  phone each time rather than it being pre-filled from a profile.
- Single outlet for v1: no outlet picker, but outlet details (address,
  hours, contact, map/directions) shown on a static "Visit Us" screen.
- Cart: add/remove items, adjust customization and quantity, apply
  voucher/stamp redemption (members only), view subtotal/tax/total.
- Choose pickup time: ASAP or scheduled for later (subject to outlet
  operating hours).
- Order confirmation with estimated ready time.
- Real-time order status tracking (Received → Preparing → Ready for
  Pickup → Completed). Logged-in users get push notifications. Guests
  track status **in-app only**: after checkout they land on a live order-
  status screen (and a shareable tracking link/URL keyed by order ID, so
  they can reopen it from a browser tab or bookmark) — no SMS.
- Order history with reorder capability — **members only**, since guest
  orders aren't tied to an account. Guests get a one-time digital receipt
  at checkout instead.
- Digital receipt per order.

### 3.7 Payment Integration
- **Gateway: HitPay (Malaysia)**. Account does not exist yet — **creating
  and verifying the HitPay merchant account (KYC/business verification) is
  a prerequisite task**, likely on the critical path since it can take a
  few days; should be kicked off early, in parallel with app development.
- Natively supports the required methods in one integration:
  - Credit/debit cards (Visa/Mastercard)
  - Online banking via **FPX**
  - E-wallets: **Touch 'n Go eWallet**, **GrabPay**, **ShopBack Pay**
- Integration approach: use HitPay's **Payment Request API** to create a
  payment link/session from the app backend (Apps Script — see 3.9/5), then
  open HitPay's hosted checkout (in-app webview or `url_launcher`) so card
  and e-wallet data never touch our own code — keeps us out of PCI-DSS
  scope.
- Order is confirmed as "Paid" only after HitPay confirms payment via
  **webhook callback to the Apps Script Web App**. Before building the
  full flow, run a **short proof-of-concept spike** to confirm Apps Script
  can reliably receive and verify HitPay's webhook POST (auth mode,
  payload format, latency) — if it proves unreliable, fall back to status
  polling or move this endpoint to a Cloud Function instead.
- Payment happens at checkout, in-app, before the order is sent to the
  outlet (prepaid pickup model).
- Payment failure/retry handling.
- **Refunds**: staff can trigger a refund for any order, any time, from
  the admin panel (no time-window restriction), which calls HitPay's
  refund API and updates the order's status/payment status in the
  `Orders` tab.

### 3.8 Notifications
- Push notifications for: order status updates, voucher/reward expiry
  reminders, new promotions (opt-in), stamp milestones.
- In-app notification center/history.

### 3.9 Admin / Outlet Staff Tools
Backend of record is **Google Sheets** (one workbook, multiple tabs), so the
admin panel is largely a friendly UI over that sheet rather than a
from-scratch CMS:

- **Admin-panel-only editing**: staff do not edit the raw Google Sheet
  directly — all menu, order, and promo changes go through the admin
  panel UI, which writes to the sheet via the Apps Script API. This keeps
  the schema consistent and avoids accidental breakage (renamed columns,
  deleted rows). The sheet itself should be locked down (view-only /
  restricted edit access) for anyone outside the admin panel's service
  account.
- **Order queue**: tab (e.g. `Orders`) with one row per order — order ID,
  items, customization, status, pickup time, payment status, customer. The
  admin panel reads/writes this tab so staff get buttons ("Mark
  Preparing / Ready / Completed", "Refund") instead of editing cells.
- **Menu & pricing**: tab (e.g. `MenuItems`) with category, name,
  description, hot/iced prices, add-on prices, availability toggle, badge
  (Best Seller/Recommended). Edited via the admin panel; the customer app
  reads this tab live (or on a short cache/poll interval) so changes show
  up without a release.
- **Promotions & vouchers**: tab (e.g. `Vouchers`) defining voucher code,
  type (Buy1Free1, % off, free item), eligible items, validity window,
  target audience (all users / new users only).
- **Loyalty configuration**: tab (e.g. `LoyaltyConfig`) for stamp earn rate
  (e.g. RM1 = 1 stamp) and a `Rewards` tab for the redemption catalog
  (reward name, stamp cost, eligible items, validity).
- **Members & stamps**: tab (e.g. `Members`) per user — stamp balance,
  active vouchers, join date; updated by backend logic on order completion,
  not manually.
- **Basic reporting**: derived from the `Orders`/`Members` tabs using
  Sheets formulas/pivot tables, or a simple reporting view in the admin
  panel if Sheets formulas aren't sufficient.

## 4. Non-Functional Requirements
- **Localization**: English and Bahasa Malaysia at minimum; currency
  formatting in MYR.
- **Performance**: menu and cart interactions should feel instant; checkout
  flow should complete in a small number of steps.
- **Security**: secure auth (OTP/JWT session handling), no plaintext
  storage of payment credentials, HTTPS everywhere, rate-limiting on OTP
  requests.
- **Availability**: ordering flow should degrade gracefully if a payment
  provider is temporarily unavailable (clear error, no lost cart).
- **Offline/poor connectivity**: menu browsing should tolerate flaky
  connections (caching); ordering/payment requires connectivity but should
  handle timeouts without double-charging.
- **Accessibility**: readable font sizes/contrast, screen-reader labels for
  key flows (menu, cart, checkout).
- **Scalability**: architecture should support adding more outlets, more
  menu categories, and delivery as a future order fulfillment option
  without a rewrite.

## 5. Tech Stack (decided)
- **App**: Flutter (iOS, Android, Web) with a state management approach
  (e.g., Riverpod or Bloc).
- **Data store**: Google Sheets (one workbook: `MenuItems`, `Orders`,
  `Members`, `Vouchers`, `LoyaltyConfig`, `Rewards` tabs).
- **API layer**: the Flutter app should **not** call the Sheets API
  directly with end-user credentials. Instead, a thin backend fronts the
  sheet:
  - **Google Apps Script Web App** bound to the workbook, exposing REST-ish
    endpoints (doGet/doPost) for menu fetch, order create, stamp
    update, voucher redeem, and the HitPay webhook receiver — simplest to
    stand up, free, no separate hosting.
  - *Alternative*: a small serverless function (Cloud Functions/Firebase
    Functions) using a service account + Google Sheets API — more
    reliable for concurrency and easier to unit test than Apps Script, at
    the cost of a second platform to manage.
  - **Decision**: expected peak volume is moderate (~20–60 orders/hour), so
    **start with Apps Script**, but mitigate the known race-condition risk
    on stamp/order updates by wrapping writes in Apps Script's
    `LockService` (pessimistic lock per critical section) rather than
    assuming Sheets handles concurrency safely. Revisit moving to Cloud
    Functions if load grows past this range or `LockService` contention
    becomes a bottleneck in practice.
- **Auth**: **Firebase Auth** (phone OTP / email) for identity — confirmed.
  Sheets has no built-in user auth, so the resulting Firebase UID becomes
  the key used in the `Members` tab.
- **Push notifications**: Firebase Cloud Messaging (FCM), since Sheets/Apps
  Script cannot push to devices on their own.
- **Payments**: HitPay (Malaysia) — Payment Request API + hosted checkout,
  webhook or status-polling to confirm payment before writing the order as
  "Paid" in the `Orders` tab.
- **Admin panel**: reuse the Flutter Web build with a staff-only
  login/route (simplest, one codebase), backed by the same Apps Script API.

### 5.1 Branding
No separate brand kit exists yet — visual design should be derived from
the Copei Coffee logo and the physical menu board (yellow/black checkered
motif, bold black display type, van/road-trip logo mark). A minimal design
system (color palette, type scale, component styles) should be proposed
early and confirmed before broad UI build-out, rather than guessed
per-screen.

## 6. Out of Scope (for now)
- Delivery ordering (only self-pickup is in scope per current
  requirements).
- Dine-in table ordering.
- Multi-currency / international expansion.

## 7. Decisions Log

All open questions from earlier drafts have been resolved:

| Decision | Answer |
|---|---|
| Outlets | Single outlet for v1 (data model keyed by `outletId` for future growth). |
| Backend/data store | Google Sheets, fronted by a Google Apps Script Web App. |
| Admin panel | Yes — admin-panel-only editing, staff never touch the raw sheet directly. |
| Payment gateway | HitPay (Malaysia); merchant account not yet created — treat setup as a critical-path prerequisite task. |
| Auth provider | Firebase Auth (phone OTP / email). |
| Push notifications | Firebase Cloud Messaging. |
| Login policy | Not required to order; required to earn/redeem stamp points and vouchers. |
| Guest order tracking | In-app only (live status screen + reopenable tracking link) — no SMS. |
| Guest → member conversion | Retroactive stamps if the guest signs up within 1 hour of ordering (matched by phone/session ID); no backfill after that. |
| Peak order volume | Moderate, ~20–60 orders/hour — Apps Script + `LockService` for concurrency safety; revisit Cloud Functions if this grows. |
| Payment confirmation | Webhook to Apps Script Web App — **spike/POC first** to validate reliability before full build-out. |
| Refund policy | Staff can refund any order, any time, via the admin panel (calls HitPay refund API). |
| Voucher/reward expiry default | 30 days (both Welcome Rewards Buy1Free1 and stamp-redeemed rewards), admin-configurable. |
| Branding | No separate brand kit — derive visual design from the logo/menu board; propose a design system early (see 5.1). |

No outstanding open questions remain from this round. New questions will
surface during implementation (e.g., specifics of the Apps Script webhook
spike, exact `LockService` critical sections) — track those separately as
they come up rather than pre-guessing them here.

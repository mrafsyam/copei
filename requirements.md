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
  identification and order-status updates via SMS, since guests won't get
  push notifications without the app's logged-in state) but does not
  create a `Members` record.
- Sign up via phone number (OTP) and/or email + password; optional social
  login (Google/Apple) for lower friction.
- On successful registration: automatic Copei Coffee Club enrollment (see
  3.3) and immediate issuance of Welcome Rewards (see 3.4).
- **Prompt to log in/sign up is shown at key moments** rather than gating
  the flow: on app launch (skippable), and at checkout with messaging like
  "Sign in to earn stamp points on this order" — so guests aren't blocked
  but are nudged to convert.
- **Guest → member conversion**: if a guest places an order and then
  creates an account shortly after (e.g., same device/session), should
  that order retroactively earn stamps? Default assumption: no — only
  orders placed while logged in earn stamps, to keep the logic simple.
  Flag if this should behave differently (see Open Questions).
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
- Voucher has defined validity (e.g., expires in N days) — must be
  configurable by admin, not hardcoded.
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
- Points expiry policy (if any) should be visible to the user, not silent.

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
  Pickup → Completed). Logged-in users get push notifications; guests get
  SMS updates to the phone number they entered at checkout (needs an SMS
  provider — see Open Questions) and/or can check status via an order-
  tracking link.
- Order history with reorder capability — **members only**, since guest
  orders aren't tied to an account. Guests get a one-time digital receipt
  at checkout instead.
- Digital receipt per order.

### 3.7 Payment Integration
- **Gateway: HitPay (Malaysia)**, which natively supports the required
  methods in one integration:
  - Credit/debit cards (Visa/Mastercard)
  - Online banking via **FPX**
  - E-wallets: **Touch 'n Go eWallet**, **GrabPay**, **ShopBack Pay**
- Integration approach: use HitPay's **Payment Request API** to create a
  payment link/session from the app backend (Apps Script — see 3.9/5), then
  open HitPay's hosted checkout (in-app webview or `url_launcher`) so card
  and e-wallet data never touch our own code — keeps us out of PCI-DSS
  scope.
- Order is confirmed as "Paid" only after HitPay confirms payment, via
  either: (a) webhook callback to a small server endpoint, or (b) polling
  HitPay's payment status API after the user returns from checkout — needs
  a decision once the backend hosting question (3.9) is settled, since
  Apps Script Web Apps can receive webhooks but with caveats (see Open
  Questions).
- Payment happens at checkout, in-app, before the order is sent to the
  outlet (prepaid pickup model).
- Payment failure/retry handling; refund flow for cancelled orders (HitPay
  supports refunds via API/dashboard).

### 3.8 Notifications
- Push notifications for: order status updates, voucher/reward expiry
  reminders, new promotions (opt-in), stamp milestones.
- In-app notification center/history.

### 3.9 Admin / Outlet Staff Tools
Backend of record is **Google Sheets** (one workbook, multiple tabs), so the
admin panel is largely a friendly UI over that sheet rather than a
from-scratch CMS:

- **Order queue**: tab (e.g. `Orders`) with one row per order — order ID,
  items, customization, status, pickup time, payment status, customer. A
  lightweight web admin panel (Flutter Web, reused from the customer app or
  a separate small app) reads/writes this tab so staff get buttons
  ("Mark Preparing / Ready / Completed") instead of editing cells directly.
  Direct Sheets editing stays available as a fallback.
- **Menu & pricing**: tab (e.g. `MenuItems`) with category, name,
  description, hot/iced prices, add-on prices, availability toggle, badge
  (Best Seller/Recommended). Staff can edit prices/availability directly in
  Sheets — the app should read this tab live (or on a short cache/poll
  interval) so changes show up in the customer app without a release.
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
    the cost of a second platform to manage. **Recommendation: start with
    Apps Script for speed; migrate this layer only (not the data model) if
    order volume or concurrency issues appear** — see Open Questions.
- **Auth**: Firebase Auth (phone OTP / email) recommended purely for
  identity — Sheets has no built-in user auth. The resulting Firebase UID
  becomes the key used in the `Members` tab.
- **Push notifications**: Firebase Cloud Messaging (FCM), since Sheets/Apps
  Script cannot push to devices on their own.
- **Payments**: HitPay (Malaysia) — Payment Request API + hosted checkout,
  webhook or status-polling to confirm payment before writing the order as
  "Paid" in the `Orders` tab.
- **Admin panel**: reuse the Flutter Web build with a staff-only
  login/route (simplest, one codebase), backed by the same Apps Script API.

## 6. Out of Scope (for now)
- Delivery ordering (only self-pickup is in scope per current
  requirements).
- Dine-in table ordering.
- Multi-currency / international expansion.

## 7. Open Questions

**Resolved:**
- Outlets: single outlet for v1. ✅
- Backend/data store: Google Sheets. ✅
- Admin panel: yes, build one. ✅
- Payment gateway: HitPay (Malaysia). ✅
- Login policy: **not required to order; required to earn/redeem stamp
  points and vouchers.** ✅

**Still open:**
- **SMS provider for guest order updates**: guests have no push
  notification channel, so status updates need SMS (or rely solely on an
  in-app tracking link they keep the tab/screen open on). Is an SMS budget
  acceptable, and is there a preferred Malaysian SMS gateway, or should
  guest status updates be tracking-link-only (no SMS) for v1?
- **Guest → member conversion**: confirmed default is that guest orders
  never retroactively earn stamps even if the guest later signs up. Confirm
  this is acceptable, or should there be a grace-period "claim this order"
  flow?
- **Concurrency & scale on Google Sheets**: Sheets/Apps Script has request
  quotas (Apps Script: ~20,000 URL Fetch calls/day on free tier, ~6 min
  execution limit per call) and no real transactions — two near-simultaneous
  stamp updates could race. Fine for a single outlet at modest order
  volume; what's the expected peak orders/hour? This determines whether
  Apps Script is sufficient at launch or we should start with the Cloud
  Functions + Sheets API alternative instead.
- **Webhook reachability for Apps Script**: Apps Script Web Apps can
  receive HitPay's webhook POST, but doGet/doPost auth modes and IP/format
  quirks need a spike to confirm reliably before committing. Should we
  timebox a proof-of-concept before finalizing this as the payment
  confirmation path?
- **Who owns/edits the Google Sheet day-to-day?** If outlet staff edit
  `MenuItems`/`Orders` directly (not just through the admin panel UI), we
  need to guard against accidental structural changes (renamed columns,
  deleted rows) breaking the app — e.g., a protected header row, data
  validation, or a "staging" tab reviewed before it goes live.
- **Auth provider**: confirm Firebase Auth for OTP/login is acceptable
  (adds Firebase as a second platform alongside Sheets), or is there a
  preference to avoid Firebase entirely and use a simpler custom OTP
  service?
- **HitPay account status**: do you already have a HitPay Malaysia merchant
  account, or does that need to be set up first (KYC/business verification
  can take a few days)?
- **Refund/cancellation policy**: who can trigger a refund (staff via admin
  panel, or manually via HitPay dashboard only) and within what time
  window after an order is placed?
- **Reward/voucher expiry defaults**: what should the default validity be
  for the Welcome Rewards Buy1Free1 voucher, and for stamp-redeemed
  rewards (e.g., 30 days)?
- **Branding assets**: do you have a logo/brand kit (colors, fonts) beyond
  the menu board, for the app's visual design?

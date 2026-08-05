# Copei Coffee — Implementation Plan

Atomic task breakdown derived from `requirements.md`. Each task has a single
clear goal and a done/not-done checkbox. Grouped into phases that build on
each other; within a phase, tasks are roughly ordered but not strictly
sequential unless noted.

## Phase 0 — Prerequisites & Setup
Goal: unblock everything else — accounts, projects, and scaffolding exist.

- [ ] Create HitPay Malaysia merchant account and complete KYC/business
      verification (start early — can take days; blocks Phase 5).
- [ ] Create Firebase project (Auth + Cloud Messaging enabled).
- [ ] Create the Google Sheets workbook with tabs: `MenuItems`, `Orders`,
      `Members`, `Vouchers`, `LoyaltyConfig`, `Rewards`.
- [ ] Create the Google Apps Script project bound to the workbook.
- [ ] Scaffold the Flutter project with iOS, Android, and Web targets
      building successfully (empty shell app).
- [ ] Set up state management approach (Riverpod or Bloc) in the Flutter
      project skeleton.
- [ ] Propose a minimal design system (color palette, type scale, component
      styles) derived from the Copei Coffee logo/menu board, for sign-off
      before broad UI build-out.

## Phase 1 — Backend Foundation (Google Sheets + Apps Script API)
Goal: a working API layer the app can call for menu, orders, and loyalty
data, safe under concurrent writes.

- [ ] Define and document the `MenuItems` row schema (category, name,
      description, hot/iced prices, add-on prices, availability, badge).
- [ ] Define and document the `Orders` row schema (order ID, items JSON,
      customization, status, pickup time, payment status, customer/guest
      identifier, timestamp).
- [ ] Define and document the `Members` row schema (Firebase UID, stamp
      balance, active vouchers, join date).
- [ ] Define and document the `Vouchers` row schema (code, type, eligible
      items, validity window, target audience).
- [ ] Define and document the `LoyaltyConfig` row schema (stamp earn rate).
- [ ] Define and document the `Rewards` row schema (reward name, stamp
      cost, eligible items, validity).
- [ ] Lock down direct Sheet access (view-only / restricted edit) so only
      the Apps Script service account and admin panel can write.
- [ ] Build Apps Script endpoint: `GET` menu (reads `MenuItems`, returns
      JSON).
- [ ] Build Apps Script endpoint: `POST` create order (writes `Orders` row,
      returns order ID).
- [ ] Build Apps Script endpoint: `GET` order status by ID (for the guest
      tracking link and in-app polling).
- [ ] Implement stamp-balance update logic wrapped in Apps Script
      `LockService` to prevent race conditions on concurrent writes.
- [ ] Build Apps Script endpoint: voucher/reward redemption (deduct
      stamps, issue voucher).
- [ ] Build Apps Script endpoint: HitPay webhook receiver (marks order
      paid, triggers stamp accrual).
- [ ] Spike/POC: confirm Apps Script Web App reliably receives and
      verifies HitPay's webhook POST (auth mode, payload format, latency)
      before relying on it as the payment-confirmation path.
- [ ] Build Apps Script endpoint: guest→member stamp conversion (matches
      phone/session ID within the 1-hour window, backfills `Members`).

## Phase 2 — Auth & Membership
Goal: users can sign up/log in, and every registered user is auto-enrolled
in the Copei Coffee Club.

- [ ] Integrate Firebase Auth phone number OTP sign-up/login.
- [ ] Integrate Firebase Auth email + password sign-up/login.
- [ ] (Optional) Integrate Google/Apple social login via Firebase Auth.
- [ ] Build password reset / OTP re-verification flow.
- [ ] Build profile screen (name, phone, email, DOB, preferred outlet,
      saved payment methods).
- [ ] On successful registration, auto-create the user's `Members` row
      (Copei Coffee Club enrollment) via the Apps Script API.
- [ ] On successful registration, auto-issue the Welcome Rewards Buy 1
      Free 1 voucher (30-day default validity) via the `Vouchers` tab.
- [ ] Build the login/sign-up prompt UI shown at app launch (skippable)
      and at checkout ("Sign in to earn stamp points").
- [ ] Wire up guest→member conversion: on signup, call the Phase 1 stamp
      conversion endpoint using the guest phone/session ID.

## Phase 3 — Menu & Ordering (Customer App)
Goal: any user, guest or member, can browse the menu and complete a paid
pickup order.

- [ ] Build menu browsing UI organized by category (Latte, Hiyodori
      Matcha, Mocktail, Chocolate, Favourite, Tea & Soda) reading live from
      the Phase 1 menu endpoint.
- [ ] Build item detail/customization UI (Hot/Iced toggle, extra shot,
      syrup add-on, price updates live with selections).
- [ ] Build cart screen (add/remove items, adjust quantity/customization,
      subtotal/tax/total).
- [ ] Build guest checkout name/phone capture step.
- [ ] Build pickup time selection (ASAP vs. scheduled, constrained to
      outlet operating hours).
- [ ] Build the static "Visit Us" screen (outlet address, hours, contact,
      map/directions).
- [ ] Build order confirmation screen with estimated ready time.
- [ ] Build in-app live order-status screen (Received → Preparing → Ready
      → Completed) with a shareable/reopenable tracking link keyed by
      order ID for guests.
- [ ] Build order history + reorder screen (members only).
- [ ] Build digital receipt (shown to guests at checkout, saved to order
      history for members).

## Phase 4 — Loyalty & Rewards (Customer App)
Goal: members can see and use their stamps, vouchers, and rewards.

- [ ] Build membership home screen (stamp count, active vouchers,
      membership QR/barcode for in-store scanning).
- [ ] Wire stamp accrual to fire automatically when an order is marked
      Paid (via the Phase 1 stamp update endpoint), for logged-in users
      only.
- [ ] Build rewards redemption catalog UI (reward name, stamp cost,
      eligible items, validity).
- [ ] Build redemption flow (select reward → stamps deducted → voucher
      generated → apply at checkout or show in-store code/QR).
- [ ] Build stamp/voucher transaction history screen.
- [ ] Apply vouchers/redeemed rewards at checkout (cart-level discount
      logic).

## Phase 5 — Payments
Goal: checkout completes a real payment via HitPay and orders only
progress once payment is confirmed.

- [ ] Integrate HitPay Payment Request API to create a payment session
      from the Apps Script backend at checkout.
- [ ] Open HitPay's hosted checkout from Flutter (in-app webview or
      `url_launcher`) for card/FPX/e-wallet payment.
- [ ] Wire payment confirmation (webhook from Phase 1) to update order
      status to "Paid" and trigger stamp accrual.
- [ ] Handle payment failure/timeout/retry without double-charging or
      losing the cart.
- [ ] Build refund action in the admin panel (any order, any time) that
      calls HitPay's refund API and updates order/payment status.

## Phase 6 — Notifications
Goal: users stay informed of order and loyalty status without polling.

- [ ] Integrate Firebase Cloud Messaging in the Flutter app (register
      device tokens for logged-in users).
- [ ] Send push notification on each order status change (logged-in
      users).
- [ ] Send push notification reminders for voucher/reward expiry.
- [ ] Send push notification for new promotions (opt-in only).
- [ ] Send push notification on stamp milestones.
- [ ] Build in-app notification center/history screen.

## Phase 7 — Admin Panel
Goal: staff can run day-to-day operations without ever touching the raw
Google Sheet.

- [ ] Build staff-only login/route (gated by role, reusing Firebase Auth).
- [ ] Build order queue view (per-order status, "Mark Preparing / Ready /
      Completed" actions).
- [ ] Build refund action wired to Phase 5's refund endpoint.
- [ ] Build menu & pricing management UI (add/edit items, prices,
      availability toggle, badges).
- [ ] Build promotions & voucher management UI (create/schedule vouchers,
      set validity and target audience).
- [ ] Build loyalty configuration UI (stamp earn rate, rewards catalog
      CRUD).
- [ ] Build basic reporting view (orders, revenue, redemptions, active
      members) sourced from `Orders`/`Members`.

## Phase 8 — Non-Functional & Polish
Goal: the app meets baseline quality, localization, and safety bars before
launch.

- [ ] Add English and Bahasa Malaysia localization (all customer-facing
      strings, MYR currency formatting).
- [ ] Add offline/caching support for menu browsing under flaky
      connectivity.
- [ ] Add rate-limiting on OTP requests.
- [ ] Accessibility pass: font sizes/contrast, screen-reader labels on
      menu, cart, and checkout flows.
- [ ] Security review: confirm no plaintext payment data is stored, HTTPS
      enforced everywhere, Apps Script endpoints are properly
      authenticated.

## Phase 9 — Testing & Launch
Goal: confidence the full system works end-to-end before release.

- [ ] End-to-end test: guest browses menu, orders, pays, tracks status via
      link.
- [ ] End-to-end test: new user signs up, receives Welcome Reward, orders,
      earns stamps.
- [ ] End-to-end test: guest orders then signs up within 1 hour, order
      retroactively earns stamps.
- [ ] End-to-end test: member redeems a stamp reward and applies it at
      checkout.
- [ ] End-to-end test: staff fulfills an order end-to-end via the admin
      panel, including a refund.
- [ ] Load-test the Apps Script `LockService` path at ~60 orders/hour to
      confirm no stamp-update races or timeouts.
- [ ] Prepare iOS App Store and Google Play Store listings/submissions.
- [ ] Deploy the Flutter Web build to hosting.

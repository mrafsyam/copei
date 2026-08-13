# Copei Coffee Backend (Google Apps Script)

`Code.gs` is the entire backend — a Google Apps Script Web App bound to
the "Copei Coffee DB" spreadsheet (see `setup-instructions/03` and `04`
for how it gets created and deployed). It's deliberately one file so the
manual deployment step is a single copy-paste; see the file's header
comment for the section layout.

## Configuration (Script Properties)

Set under the Apps Script editor's Project Settings → Script Properties:

| Property | Value | Status |
|---|---|---|
| `API_KEY` | `8a9b20cd9493902bb1865a6ed4da92fad00f6e59d287bc02` | Generated for this project — matches `AppConfig.backendApiKey` in the Flutter app. Don't regenerate it without updating both sides. |
| `HITPAY_SALT` | (from HitPay's API Keys page) | Pending — set once `setup-instructions/01-hitpay-account-setup.md` is done. |
| `HITPAY_API_KEY` | (from HitPay's API Keys page) | Pending — same step. Used to create payment requests and refunds (Phase 5). |
| `HITPAY_API_BASE_URL` | optional, defaults to `https://api.hit-pay.com/v1` | Set to `https://api.sandbox.hit-pay.com/v1` to test against HitPay's sandbox instead of production. |
| `WEB_APP_BASE_URL` | optional, defaults to this deployment's own URL | Set once the Flutter web app is deployed somewhere (Firebase Hosting, Vercel, etc.) — used as HitPay's post-payment redirect target. |

This repo is private, so committing the API_KEY value here is an accepted
tradeoff for simplicity at this project's scale — it only gates writes to
a single coffee shop's own Sheets-backed API, not a payment credential.

## Endpoints

Base URL is whatever the deployment gives you
(`https://script.google.com/macros/s/.../exec`).

**GET** (`?action=...`; the Flutter client sends `apiKey` on every GET,
not just the ones marked below, but only the marked ones actually check
it server-side)
| action | params | purpose |
|---|---|---|
| `ping` (or no `action` at all) | — | health check |
| `menu` | — | list available menu items |
| `orderStatus` | `orderId` | look up one order's status — deliberately open, no `apiKey`: this is the guest "shareable tracking link" (requirements.md §3.6), meant to work as a bare URL |
| `memberOrders` † | `apiKey`, `memberId` | list a member's past orders, newest first (order history) |
| `member` † | `apiKey`, `memberId` | fetch a member's profile (name/email/phone/dob) + stamp balance |
| `rewards` | — | list the active redemption catalog |
| `memberVouchers` † | `apiKey`, `memberId` | list a member's vouchers (welcome + redeemed), newest first |
| `stampHistory` † | `apiKey`, `memberId` | list a member's stamp earn/redeem transactions, newest first |
| `notifications` † | `apiKey`, `memberId` | a member's notification feed (broadcasts + ones targeted at them), newest first |
| `staffLookup` † | `apiKey`, `email` | bootstrapping check after a staff Firebase sign-in: is this email an active `Staff` row? |
| `adminOrders` †† | `apiKey`, `staffEmail` | every order (guest + member), newest first, capped at 200 |
| `adminMenu` †† | `apiKey`, `staffEmail` | every menu item including unavailable ones, full fields |
| `adminReport` †† | `apiKey`, `staffEmail` | aggregate stats: total/paid orders, revenue, redemptions, active members |
| `adminLoyaltyConfig` †† | `apiKey`, `staffEmail` | every `LoyaltyConfig` row as-is (current key/value/description), for prefilling the admin config form |
| `adminRewards` †† | `apiKey`, `staffEmail` | every rewards-catalog entry including inactive ones, full fields |

† requires `apiKey`. For `staffLookup` that's the only check possible —
it's the bootstrapping call that determines *whether* the caller is
staff. For the `memberId`-scoped reads, it stops a bare URL (with a
guessed/obtained `memberId`, e.g. from the membership QR code shown at
checkout) from pulling that member's PII with zero credentials — see
"No per-user authentication" below for what it *doesn't* stop. ††
requires `apiKey` **and** a `staffEmail` that's an active row in `Staff`
(see "Admin authorization" below) — unlike the plain `memberId`-scoped
reads, these return data for every customer at once, not just one
member's own record, so they get the stronger check.

**POST** (JSON body with an `action` field; write actions also require
`apiKey` matching `API_KEY`; †† actions also require `staffEmail`)
| action | purpose |
|---|---|
| `createOrder` | create a new order (guest or member). Accepts an optional `voucherCode` — validated and priced server-side (see below), replacing the old caller-supplied `discount` field. |
| `updateOrderStatus` †† | move an order through Received → Preparing → Ready → Completed; notifies the member if it belongs to one |
| `redeemReward` | spend stamps on a catalog reward, issues a voucher, logs a `StampTransactions` entry |
| `convertGuestOrders` | backfill stamps for a guest order claimed within 1 hour of signup |
| `registerMember` | auto-enrollment on sign-up: creates the `Members` row and issues the Welcome Rewards Buy 1 Free 1 voucher. Idempotent — safe to call again for an already-registered `memberId`. |
| `updateMember` | edit profile fields (`name`, `email`, `phone`, `dob`, `preferredOutletId`) |
| `registerDeviceToken` | `{memberId, fcmToken}` — stores a member's current FCM device token (storage only; see "Notifications" below for what still needs a real send) |
| `createPayment` | `{orderId}` — creates a HitPay Payment Request, returns `{paymentUrl, hitpayPaymentId}` for the app to open |
| `refundOrder` †† | `{orderId}` — refunds a paid order in full via HitPay's API, sets `paymentStatus` to `Refunded` |
| `upsertMenuItem` †† | create (no `itemId`) or update (with `itemId`) a menu item |
| `issuePromoVoucher` †† | `{memberId, ...}` — issue a voucher directly to one member (see "Promo vouchers are member-targeted" below) |
| `updateLoyaltyConfig` †† | `{key, value}` — upsert a `LoyaltyConfig` row (e.g. `stampEarnRatePerRM`) |
| `upsertReward` †† | create (no `rewardId`) or update (with `rewardId`) a rewards-catalog entry |
| `createNotification` †† | `{title, body, type?, memberId?}` — author a notification; omit `memberId` to broadcast to everyone |

**POST** (`?action=hitpayWebhook`, form-urlencoded — sent by HitPay
itself, not the app)
Verifies the HitPay signature (see the big comment above
`HitPayWebhook_verifySignature_` in `Code.gs`), then marks the matching
order paid and accrues stamps if it belongs to a member.

## Admin authorization

Admin actions (marked †† above) go through `requireStaff_`, not just
`requireApiKey_`: the caller must also send a `staffEmail` that's an
`active` row in the `Staff` sheet tab. The Flutter admin panel only ever
sends the *signed-in* staff member's own email — getting one requires a
real Firebase sign-in first (see `AdminAuthController` in the Flutter
app) — but the backend check itself is just a lookup, not a
cryptographic verification that the request actually came from that
person. Same accepted-risk model as the rest of this backend (see "No
per-user authentication" below), just applied one notch stronger for
admin actions specifically, since they can touch every customer's data
at once instead of just one member's own.

## Notifications: in-app feed now, real push later

Phase 6 asks for push notifications on order status changes, voucher
expiry, promotions, and stamp milestones. This backend implements the
**storage and delivery-to-the-app** half of that — `Notifications` rows,
written either by staff (`createNotification`) or automatically
(`NotificationService_notifyMember_`, called from order status updates
and stamp accrual) — and the Flutter app polls/fetches them into an
in-app notification center. That part is real and works today with zero
Firebase configuration.

What it is *not*: an actual OS-level push alert that shows up while the
app is closed. That needs Firebase Cloud Messaging device tokens and a
live Firebase project — the Flutter side requests notification
permission, gets a token, and calls `registerDeviceToken` to store it
against the signed-in member (`Members.fcmToken`), but this backend never
calls the FCM Admin API to actually *send* anything with that token; it's
inert until `setup-instructions/02` is done, same limitation as every
other Firebase-dependent feature in this app, plus one more gap even once
that's done: nothing here sends. A real send would need either an
Apps Script `UrlFetchApp` call to FCM's HTTP v1 API (with a service
account) triggered from `NotificationService_notifyMember_`/`_create`, or
a separate small server — neither is built. Voucher
expiry reminders specifically also need a daily trigger to actually fire
on a schedule — see the comment above
`NotificationService_checkExpiringVouchers` in `Code.gs` for the
(manual, one-time) Apps Script Trigger setup that enables it.

## Promo vouchers are member-targeted, not broadcast codes

`issuePromoVoucher` issues a voucher to one specific member, not a shared
code many people can redeem. The `Vouchers` schema and
`VoucherService_applyVoucher_`'s ownership check were both built around
"one voucher, one owner" from Phase 1 onward; supporting a real
broadcast/campaign code (redeemable by anyone, tracked per-redemption)
would need schema changes, not just a new admin form. For now, "send a
promo to everyone" means issuing it to members one at a time (or looping
the admin UI over a list) rather than a single shared code.

## Known limitations / TODOs

- **HitPay webhook signature is unverified against a real payload.** The
  algorithm implemented (sorted key+value concatenation, HMAC-SHA256,
  hex, compared to an `hmac` field) is the commonly documented method for
  HitPay's classic Payment Request `webhook` callback, but HitPay's public
  docs didn't expose the exact field-level spec when this was written.
  **Confirm this against a live webhook payload as the Phase 1 "webhook
  POC" task in `plan.md`** before trusting it for real payments — this
  needs a live HitPay account (Step 1) and a live deployment (Step 4),
  both currently deferred.
- **No per-user authentication.** `apiKey` is a single shared secret for
  the whole app, not per-user. A `memberId` sent in a request is trusted
  as-is rather than cryptographically verified against a Firebase ID
  token — so anyone with the API key (baked into the app's own client
  bundle, not truly secret to someone who has installed/loaded the app)
  can request any member's data by `memberId`, or claim to be any member
  on a write. This is consistent with the "start simple on Apps Script"
  decision in `requirements.md`. Acceptable for an MVP at single-outlet
  scale; revisit (e.g. move identity-sensitive reads/writes to a Cloud
  Function that verifies Firebase ID tokens properly) if that risk stops
  being acceptable.
  **Fixed as part of a security review**: the `memberId`-scoped GET reads
  (`member`, `memberOrders`, `memberVouchers`, `stampHistory`,
  `notifications`) previously checked *nothing at all* — not even
  `apiKey` — despite `member` returning email/phone/dob. They now require
  `apiKey` via `requireApiKeyFromParams_`, matching the threat model this
  bullet describes (bounded by the shared secret, not truly per-user)
  instead of being wide open to anyone who obtained a `memberId`. The
  Flutter client (`ApiClient._getRaw`) was also fixed to actually send
  `apiKey` on every GET — it previously sent it on POST only, which meant
  the admin panel's own GET-based screens (order queue, menu management,
  reports, loyalty config, rewards) would have failed `requireStaff_`'s
  `apiKey` check against a real deployment.
- ~~Voucher/discount amounts in `createOrder` are trusted from the
  caller~~ — **fixed in Phase 4**: `createOrder` now takes a `voucherCode`
  instead of a raw `discount`, and `VoucherService_applyVoucher_`
  validates ownership/status/expiry/eligibility and computes the discount
  server-side before the order is written.
- **HitPay payment-request creation and refund calls are unverified
  against real requests**, same category of issue as the webhook
  signature above — see the comments above
  `PaymentService_createPaymentRequest` and `PaymentService_refundOrder`
  in `Code.gs`. In particular, the refund endpoint path is a best-effort
  match to HitPay's documented conventions (their docs site didn't render
  the refund reference page for this environment's fetch tooling) — treat
  it as needing confirmation, not as verified.
- ~~No admin panel yet to trigger a refund from~~ — **built in Phase 7**:
  the admin order queue screen has a refund action wired to this
  endpoint.
- **Voucher expiry reminders need a manual trigger setup** — see
  "Notifications: in-app feed now, real push later" above.
- **`issuePromoVoucher` is member-targeted only** — see "Promo vouchers
  are member-targeted, not broadcast codes" above.
- **No FCM Admin API send is wired up.** `registerDeviceToken` stores a
  device token; nothing calls FCM to actually push with it. See
  "Notifications: in-app feed now, real push later" above.
- **Concurrency**: only stamp-balance read-modify-write sections
  (`LoyaltyService_accrueStamps_`, `LoyaltyService_redeemReward`) are
  wrapped in `LockService`. `createOrder`'s `appendRow` (including voucher
  validation) and `VoucherService_applyVoucher_`'s status update are not
  locked — a plausible but low-probability race is the same member
  applying the same voucher to two near-simultaneous orders. Acceptable
  at this app's scale; Sheets serializes individual `appendRow`/`setValue`
  calls safely regardless, so the failure mode is "voucher used twice,"
  not data corruption.

## Testing without the Flutter app

Once deployed, you can exercise the API directly, e.g.:

```bash
# Health check
curl "https://script.google.com/macros/s/XXXX/exec"

# Menu
curl "https://script.google.com/macros/s/XXXX/exec?action=menu"

# Create an order (replace apiKey with the real API_KEY value)
curl -X POST "https://script.google.com/macros/s/XXXX/exec" \
  -H "Content-Type: text/plain" \
  -d '{"action":"createOrder","apiKey":"...","guestName":"Test","guestPhone":"0123456789","items":[{"itemId":"latte-01","variant":"iced","quantity":1}]}'

# Create an order as a member, applying a voucher
curl -X POST "https://script.google.com/macros/s/XXXX/exec" \
  -H "Content-Type: text/plain" \
  -d '{"action":"createOrder","apiKey":"...","memberId":"abc123","voucherCode":"WELCOME-AB12CD","items":[{"itemId":"latte-01","variant":"iced","quantity":1}]}'

# Rewards catalog (no apiKey needed) / a member's vouchers / stamp history
# (memberId-scoped reads need apiKey — see "No per-user authentication" above)
curl "https://script.google.com/macros/s/XXXX/exec?action=rewards"
curl "https://script.google.com/macros/s/XXXX/exec?action=memberVouchers&apiKey=...&memberId=abc123"
curl "https://script.google.com/macros/s/XXXX/exec?action=stampHistory&apiKey=...&memberId=abc123"

# Create a HitPay payment request for an order (needs HITPAY_API_KEY set)
curl -X POST "https://script.google.com/macros/s/XXXX/exec" \
  -H "Content-Type: text/plain" \
  -d '{"action":"createPayment","apiKey":"...","orderId":"CP..."}'

# Refund a paid order (needs HITPAY_API_KEY set)
curl -X POST "https://script.google.com/macros/s/XXXX/exec" \
  -H "Content-Type: text/plain" \
  -d '{"action":"refundOrder","apiKey":"...","orderId":"CP..."}'

# Staff bootstrapping check (after the person's Firebase sign-in)
curl "https://script.google.com/macros/s/XXXX/exec?action=staffLookup&apiKey=...&email=you@example.com"

# Admin: order queue / menu / report / loyalty config / rewards (needs a row in the Staff tab)
curl "https://script.google.com/macros/s/XXXX/exec?action=adminOrders&apiKey=...&staffEmail=you@example.com"
curl "https://script.google.com/macros/s/XXXX/exec?action=adminReport&apiKey=...&staffEmail=you@example.com"
curl "https://script.google.com/macros/s/XXXX/exec?action=adminLoyaltyConfig&apiKey=...&staffEmail=you@example.com"
curl "https://script.google.com/macros/s/XXXX/exec?action=adminRewards&apiKey=...&staffEmail=you@example.com"

# Admin: create/update a menu item
curl -X POST "https://script.google.com/macros/s/XXXX/exec" \
  -H "Content-Type: text/plain" \
  -d '{"action":"upsertMenuItem","apiKey":"...","staffEmail":"you@example.com","category":"Latte","name":"Latte","priceIced":9.9,"priceHot":9.9}'

# Admin: create a notification (omit memberId to broadcast to everyone)
curl -X POST "https://script.google.com/macros/s/XXXX/exec" \
  -H "Content-Type: text/plain" \
  -d '{"action":"createNotification","apiKey":"...","staffEmail":"you@example.com","title":"New drink!","body":"Try our Hiyodori Matcha.","type":"promotion"}'

# A member's notification feed
curl "https://script.google.com/macros/s/XXXX/exec?action=notifications&apiKey=...&memberId=abc123"

# Register a member's FCM device token (storage only, see "Notifications" above)
curl -X POST "https://script.google.com/macros/s/XXXX/exec" \
  -H "Content-Type: text/plain" \
  -d '{"action":"registerDeviceToken","apiKey":"...","memberId":"abc123","fcmToken":"..."}'
```

Use `text/plain` as the content type from any client (including the
future Flutter app) — Apps Script Web Apps don't handle CORS preflight
requests for `application/json`, so sending as `text/plain` while still
JSON-encoding the body avoids a failed preflight. `doPost` parses
`e.postData.contents` as JSON regardless of the declared content type.

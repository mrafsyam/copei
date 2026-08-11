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

**GET** (`?action=...`)
| action | params | purpose |
|---|---|---|
| `ping` (or no `action` at all) | — | health check |
| `menu` | — | list available menu items |
| `orderStatus` | `orderId` | look up one order's status |
| `memberOrders` | `memberId` | list a member's past orders, newest first (order history) |
| `member` | `memberId` | fetch a member's profile + stamp balance |
| `rewards` | — | list the active redemption catalog |
| `memberVouchers` | `memberId` | list a member's vouchers (welcome + redeemed), newest first |
| `stampHistory` | `memberId` | list a member's stamp earn/redeem transactions, newest first |

**POST** (JSON body with an `action` field; write actions also require
`apiKey` matching `API_KEY`)
| action | purpose |
|---|---|
| `createOrder` | create a new order (guest or member). Accepts an optional `voucherCode` — validated and priced server-side (see below), replacing the old caller-supplied `discount` field. |
| `updateOrderStatus` | move an order through Received → Preparing → Ready → Completed (for the future admin panel) |
| `redeemReward` | spend stamps on a catalog reward, issues a voucher, logs a `StampTransactions` entry |
| `convertGuestOrders` | backfill stamps for a guest order claimed within 1 hour of signup |
| `registerMember` | auto-enrollment on sign-up: creates the `Members` row and issues the Welcome Rewards Buy 1 Free 1 voucher. Idempotent — safe to call again for an already-registered `memberId`. |
| `updateMember` | edit profile fields (`name`, `email`, `phone`, `dob`, `preferredOutletId`) |
| `createPayment` | `{orderId}` — creates a HitPay Payment Request, returns `{paymentUrl, hitpayPaymentId}` for the app to open |
| `refundOrder` | `{orderId}` — refunds a paid order in full via HitPay's API, sets `paymentStatus` to `Refunded` |

**POST** (`?action=hitpayWebhook`, form-urlencoded — sent by HitPay
itself, not the app)
Verifies the HitPay signature (see the big comment above
`HitPayWebhook_verifySignature_` in `Code.gs`), then marks the matching
order paid and accrues stamps if it belongs to a member.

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
  the whole app, not per-user. A `memberId` sent in a request body is
  trusted as-is rather than cryptographically verified against a Firebase
  ID token. This is consistent with the "start simple on Apps Script"
  decision in `requirements.md`, but means anyone with the API key could
  in principle claim to be any member. Acceptable for an MVP at
  single-outlet scale; revisit (e.g. move identity-sensitive writes to a
  Cloud Function that verifies Firebase ID tokens properly) if that risk
  stops being acceptable.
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
- **No admin panel yet to trigger a refund from** — `refundOrder` is a
  complete, callable backend action, but the UI surface for it is Phase 7
  (admin panel), not built yet. Usable directly via the curl recipe below
  in the meantime.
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

# Rewards catalog / a member's vouchers / stamp history
curl "https://script.google.com/macros/s/XXXX/exec?action=rewards"
curl "https://script.google.com/macros/s/XXXX/exec?action=memberVouchers&memberId=abc123"
curl "https://script.google.com/macros/s/XXXX/exec?action=stampHistory&memberId=abc123"

# Create a HitPay payment request for an order (needs HITPAY_API_KEY set)
curl -X POST "https://script.google.com/macros/s/XXXX/exec" \
  -H "Content-Type: text/plain" \
  -d '{"action":"createPayment","apiKey":"...","orderId":"CP..."}'

# Refund a paid order (needs HITPAY_API_KEY set)
curl -X POST "https://script.google.com/macros/s/XXXX/exec" \
  -H "Content-Type: text/plain" \
  -d '{"action":"refundOrder","apiKey":"...","orderId":"CP..."}'
```

Use `text/plain` as the content type from any client (including the
future Flutter app) — Apps Script Web Apps don't handle CORS preflight
requests for `application/json`, so sending as `text/plain` while still
JSON-encoding the body avoids a failed preflight. `doPost` parses
`e.postData.contents` as JSON regardless of the declared content type.

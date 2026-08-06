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
| `API_KEY` | `8a9b20cd9493902bb1865a6ed4da92fad00f6e59d287bc02` | Generated for this project — the Flutter app will use the same value once it starts calling write endpoints (Phase 3+). Don't regenerate it without updating both sides. |
| `HITPAY_SALT` | (from your HitPay account's webhook/API key settings) | Pending — set once `setup-instructions/01-hitpay-account-setup.md` is done. |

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

**POST** (JSON body with an `action` field; write actions also require
`apiKey` matching `API_KEY`)
| action | purpose |
|---|---|
| `createOrder` | create a new order (guest or member) |
| `updateOrderStatus` | move an order through Received → Preparing → Ready → Completed (for the future admin panel) |
| `redeemReward` | spend stamps on a catalog reward, issues a voucher |
| `convertGuestOrders` | backfill stamps for a guest order claimed within 1 hour of signup |
| `registerMember` | auto-enrollment on sign-up: creates the `Members` row and issues the Welcome Rewards Buy 1 Free 1 voucher. Idempotent — safe to call again for an already-registered `memberId`. |
| `updateMember` | edit profile fields (`name`, `email`, `phone`, `dob`, `preferredOutletId`) |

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
- **Voucher/discount amounts in `createOrder` are trusted from the
  caller**, not re-validated against the `Vouchers`/`Rewards` tabs
  server-side. Phase 4 (loyalty redemption UI) should close this gap
  before real vouchers are in use.
- **Concurrency**: only stamp-balance read-modify-write sections
  (`LoyaltyService_accrueStamps_`, `LoyaltyService_redeemReward`) are
  wrapped in `LockService`. `createOrder`'s `appendRow` is not locked —
  Sheets serializes individual `appendRow` calls safely, so this is fine
  at the ~20–60 orders/hour volume this was sized for (see
  `requirements.md`).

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
```

Use `text/plain` as the content type from any client (including the
future Flutter app) — Apps Script Web Apps don't handle CORS preflight
requests for `application/json`, so sending as `text/plain` while still
JSON-encoding the body avoids a failed preflight. `doPost` parses
`e.postData.contents` as JSON regardless of the declared content type.

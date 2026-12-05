# Copei Coffee ordering app

A Flutter web (and Android) app where customers pick drinks, enter their
name and phone, pay with Copei's DuitNow QR, and send the order to Copei on
WhatsApp. There is no backend: the WhatsApp chat is the order record.

Live site: https://mrafsyam.github.io/copei/ (deployed from `main`).

> The earlier version with the Apps Script backend, Firebase sign-in,
> loyalty stamps, HitPay and the staff panel is kept on the
> `_with_backend` branch. `requirements.md` and `plan.md` describe that
> version.

## How an order works

1. The customer picks drinks (temperature, flavour, add-ons), then enters
   name, a Malaysian mobile number and a pickup time at checkout. Pickup
   is "ASAP (about 10 min)" while Copei is open, or a half-hour slot
   between now and 1:30 AM; closed or past times can't be picked.
2. **Continue to payment** saves the order on the customer's phone and
   opens the Pay screen. Nothing is sent yet, and the cart is kept until
   the order is sent, so **Edit order** can change it before paying.
3. The Pay screen has two steps in a fixed order:
   - **1. Pay:** the total (with Copy amount), Copei's DuitNow QR with
     **Save QR to phone**, and how to pay from the same phone. The
     customer taps **I've paid**.
   - **2. Send on WhatsApp** (locked until paid): opens Copei's chat with
     the order typed in; the customer attaches the receipt and presses
     Send. Back in the app, they answer "Did you press Send?".
4. Copei checks the payment in the bank app and confirms on WhatsApp.

The Pay screen has its own URL (`/#/pay`) and the order, with its step, is
kept on the phone for 12 hours, so it survives the browser reloading while
the customer is in their banking app. The home screen shows a banner back
to it that says which step the order is on.

## Things to change

| What | Where |
| --- | --- |
| DuitNow QR (currently a **sample**) | Replace `app/assets/payment/duitnow_qr.png`, same file name |
| WhatsApp number, opening hours | `app/lib/core/outlet_info.dart`, plus `outletHours`, `homeOpenNow` and `homeClosedNow` in `app/lib/l10n/app_en.arb` and `app_ms.arb` |
| Pickup slot spacing and lead time | `app/lib/core/pickup_slots.dart` |
| Menu items, prices, flavours | `app/lib/features/menu/menu_data.dart` |
| Add-ons (Extra Shot, Extra syrup pump) | `addOnCatalog` in `app/lib/features/cart/cart_models.dart` |
| WhatsApp message format | `whatsAppMessage` in `app/lib/features/order/pending_order.dart` |

Pushing to `main` redeploys the site.

## Develop

```sh
cd app
flutter pub get
flutter test
flutter run -d chrome
```

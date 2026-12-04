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
   name, phone and pickup time at checkout.
2. **Place order** saves the order on the customer's phone and opens the
   Pay screen. Nothing is sent yet.
3. The Pay screen shows the total (with a Copy button), Copei's DuitNow
   QR (with Save QR) and **Send order on WhatsApp**, which opens Copei's
   chat with the order typed in. The customer can pay before or after
   sending, and attaches the receipt screenshot in the chat.
4. Copei checks the payment in the bank app and confirms on WhatsApp.

The Pay screen has its own URL (`/#/pay`) and the order is kept on the
phone for 12 hours, so it survives the browser reloading while the customer
is in their banking app. The home screen shows a banner back to it.

## Things to change

| What | Where |
| --- | --- |
| DuitNow QR (currently a **sample**) | Replace `app/assets/payment/duitnow_qr.png`, same file name |
| WhatsApp number, opening hours | `app/lib/core/outlet_info.dart`, plus `outletHours` in `app/lib/l10n/app_en.arb` and `app_ms.arb` |
| Menu items, prices, flavours | `app/lib/features/menu/menu_data.dart` |
| Add-ons (Extra Shot, Syrup) | `addOnCatalog` in `app/lib/features/cart/cart_models.dart` |
| WhatsApp message format | `whatsAppMessage` in `app/lib/features/order/pending_order.dart` |

Pushing to `main` redeploys the site.

## Develop

```sh
cd app
flutter pub get
flutter test
flutter run -d chrome
```

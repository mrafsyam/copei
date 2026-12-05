# Copei Coffee: design system

Taken from Copei's logo and physical menu board: an amber gradient
background, black checkered trim, chunky display lettering and a red
banner. The code is the source of truth: `app/lib/theme/app_colors.dart`
and `app/lib/theme/app_theme.dart`. Update this file when those change.

## Colors

| Token | Hex | Use |
|---|---|---|
| `amber` | `#FAB21B` | Brand colour: app bar, hero gradient, snackbar action text |
| `amberDark` | `#EC8526` | Hero gradient corner, warning borders, progress spinners |
| `amberLight` | `#F9E086` | Hero gradient corner |
| `amberPale` | `#FCF0C3` | Price pills, quantity steppers, the "Did you press Send?" box |
| `ink` | `#35363A` | Text, icons, primary buttons, and every **selected** state (see below) |
| `inkSoft` | `#4A4B50` | Secondary text |
| `cream` | `#FFF6E5` | App background; text on ink |
| `creamLight` | `#FFFBF3` | Dialogs, snackbar text |
| `roast` | `#6F4518` | Prices, text buttons, illustration accents |
| `redDark` | `#BB362B` | Menu badges ("Best Seller"), cart count, the "Closed" dot. Plain red `#EA4436` is for illustrations only: white text on it fails contrast. |
| `whatsApp` | `#0E7A43` | The Send on WhatsApp button and banner. A darker WhatsApp green, so white text passes WCAG AA (about 5.4:1). |
| `success` | `#29702D` | Paid / sent ticks, the "Open now" dot |
| `warning` | `#975A00` | "We're closed right now" |
| `error` / `errorBg` | `#C62828` / `#FBE3E1` | Form errors |
| `outline` | `#E3D6BC` | Card borders, dividers, unselected chips |

Hero gradient: `amberLight → amber → amberDark`, top left to bottom right.

## Typography

- **Bungee** (bundled, OFL) for headlines and titles only: screen titles,
  category headings, step titles, dialog titles. It has one weight and
  gets hard to read small, so never use it for body text or below 18px.
- **Roboto** (bundled Regular and Bold) for everything else. Bold (700 to
  900) for names, prices and buttons.
- Both fonts are bundled rather than loaded from Google Fonts, because
  the CDN fails silently on networks that block it.

## Components

- **Selected state: one look everywhere.** Ink fill with cream text
  (category and pickup-time chips, temperature buttons), or an ink
  outline with an ink tick (add-ons). Radios are ink. Don't use amber or
  green to mean "selected".
- **Primary button:** ink fill, cream text, 16px radius, at least 52px
  tall. One primary button per step.
- **Outlined button:** ink outline, for the second action in a step
  ("Copy amount", "I've paid").
- **WhatsApp button:** `whatsApp` green with white text, used only for
  sending the order.
- **Cards:** white, 1px `outline` border, 18 to 20px radius. The step the
  customer is on gets a 1.5px ink border.
- **Chips:** pill shaped (30px radius), white with an outline border
  when not selected.
- **Badges:** small `redDark` label after the drink name. Names wrap to
  two lines instead of being cut off by the badge.
- **Snackbars:** ink, floating, with one action at most (for example
  "View cart").
- **Tap targets:** at least 48px, including quantity +/- buttons.

## Layout

- Phone first. Content is a single column with 16px side padding.
- The home header (greeting, open/closed line, order banner) scrolls
  away; the category chips stay pinned, with a fade on the right edge
  to show there are more.
- Actions that finish a screen sit in a pinned bottom bar with the
  total: Add to cart (with quantity), Checkout, Continue to payment.
- Pay screen: two numbered steps in a fixed order, **1 Pay**, then
  **2 Send on WhatsApp**. Step 2 stays locked until the customer taps
  "I've paid".

## Voice

- Plain and short. Say what happens next ("Continue to payment", not
  "Place order", because nothing is sent yet).
- Prices: `RM 9.00`. Extras: `+RM 1.00`. Times: `9:30 PM`.
- Every customer-facing string is in English and Bahasa Melayu
  (`app/lib/l10n`). The WhatsApp order message is always English, so
  the owner gets one format.

# Copei Coffee — Visual Design System

Derived from the logo and the physical menu board (amber gradient
background, black checkered trim, bold black display type, red
call-to-action banner). Colours are pixel-sampled from the board photo.
Implemented in `app/lib/theme/` (`app_colors.dart`, `app_theme.dart`).

## Palette

| Token | Hex | Use |
|---|---|---|
| `amber` | `#FAB21B` | Brand colour: app bar, selected state fill, hero gradient middle |
| `amberDark` | `#EC8526` | Hero gradient corner, Pay warning border |
| `amberLight` | `#F9E086` | Hero gradient corner |
| `amberPale` | `#FCF0C3` | Price pills, quantity steppers, warning panels |
| `ink` | `#35363A` | Text, primary buttons, icons, selected border and check |
| `inkSoft` | `#4A4B50` | Secondary text |
| `cream` | `#FFF6E5` | App background |
| `creamLight` | `#FFFBF3` | Button text on ink, quiet panels, locked steps |
| `red` / `redDark` | `#EA4436` / `#BB362B` | Badges and the cart count use `redDark` (white text passes AA) |
| `roast` / `espresso` | `#6F4518` / `#4A2C17` | Prices, stepper icons, illustration accents |
| `whatsApp` | `#0E7A43` | Send order on WhatsApp only (darkened so white text passes AA) |
| `success` / `warning` / `error` | `#29702D` / `#975A00` / `#C62828` | Open status, sent banner, closed notice, form errors |
| `outline` | `#E3D6BC` | Card borders, dividers, unselected chips |

Hero gradient: `amberLight → amber → amberDark`, top-left to bottom-right.

## Type

- **Display: Bungee** (bundled), matching the board's stencil wordmark.
  Used for app bar titles, section headings (LATTE, YOUR CART) and big
  totals only. It has one weight and gets hard to read small or dense.
- **Everything else: Roboto** (bundled, not fetched from Google Fonts),
  with bold weights (700–900) for titles and the hero greeting.

## Selected state (one look everywhere)

Every "picked" control uses the same treatment, so customers learn it
once:

- **Fill:** `amber`
- **Border:** `ink`, 1.5px
- **Mark:** an `ink` check (chip checkmark, segment check, `check_circle` on add-ons)
- **Unselected:** white fill, `outline` border

This applies to flavour chips, pickup-time chips, the Iced/Hot segments,
add-on rows and the category chips (which skip the check to stay
compact). Radios are `ink`.

## Prices

- **Menu cards:** show "from RM x" when a drink has several prices.
- **Option prices:** shown only as extras over the cheapest choice ("Iced · +RM 1.00", "Hazelnut · +RM 1.00"). The cheapest option and Original show no price.
- **Running total:** the Add to cart button carries the live total.

## Components

- **Buttons:** primary is an `ink` fill with `creamLight` text and 16px corners, at least 52px tall. Secondary is an `ink` outline. Text buttons are `roast`.
- **Cards:** white fill, `outline` border, 18–20px corners. Used for menu items, cart lines, checkout sections and Pay steps.
- **Pinned bottom bars:** white with an `outline` top border. They hold the total and the main action on the drink page (with quantity), cart and checkout.
- **Steppers:** `amberPale` pill with full-size (48px) − / + buttons.
- **Pay steps:** a numbered marker that changes with the step's state.
  - **Active:** `amber` circle, `ink` card border.
  - **Done:** `ink` circle with a white check.
  - **Locked:** white circle and a `creamLight` card until the step before it is done.
- **Horizontal scrollers:** category chips and pickup times fade at whichever edge has more to swipe to.

## Status

- **Palette and fonts:** in use, matching the code.
- **Still to confirm:** logo files (SVG/PNG with a transparent background) for a crisper app bar mark and splash.

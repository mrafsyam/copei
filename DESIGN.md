# Copei Coffee — Visual Design System (v1 proposal)

Derived from the existing logo and physical menu board (yellow/amber
background, black checkered trim, bold black display type, red
call-to-action banner). Implemented in `app/lib/theme/`.

## Palette

| Token | Hex | Use |
|---|---|---|
| Amber | `#F5A623` | Primary brand color — app bar, primary surfaces, badges |
| Amber Dark | `#E08A00` | Pressed/hover states, emphasis |
| Ink | `#1B1A17` | Primary text, buttons, icons — matches the menu board's black |
| Cream | `#FFF6E5` | App background, card fields — warm neutral instead of stark white |
| Red | `#E23B2E` | Secondary accent — promos, urgent CTAs (matches the menu board's red banner) |
| Success / Warning / Error | `#2E7D32` / `#B26A00` / `#C62828` | Order status, form validation |
| Outline | `#E3D6BC` | Card borders, dividers |

## Type

Uses Flutter's default Material 3 type scale with bold weights
(700–900) on headlines and titles to match the menu board's chunky
display lettering. No custom font is bundled yet — if the brand has a
specific typeface (the logo's lettering looks like a bold condensed
sans), share the font files and we'll add it as a custom Flutter font.

## Components

- **Buttons**: solid ink-colored fill, cream text, rounded corners (12px).
- **Cards**: white fill, thin outline border, rounded corners (16px) —
  used for menu items and order rows.
- **Chips**: used for category filters and customization options
  (Hot/Iced, add-ons), amber when selected.

## Status: needs sign-off

This is a starting point, not final branding. Confirm before broad UI
build-out (Phase 3 onward):
- [ ] Palette approved as-is, or adjust specific colors
- [ ] Any existing brand font files to incorporate
- [ ] Logo file(s) in a usable format (SVG/PNG with transparent
      background) for use in the app's splash screen and app bar

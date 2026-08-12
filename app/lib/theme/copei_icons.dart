import 'package:flutter/material.dart';

/// Maps a menu category name to a representative Material icon, so every
/// item card gets a themed glyph instead of a blank placeholder — the
/// "icons" half of the brief, standing in for category photography this
/// repo doesn't have.
///
/// Matching is loose (substring, case-insensitive) so real menu categories
/// typed slightly differently ("Iced Latte" vs "Latte") still resolve
/// sensibly, with a coffee cup as the safe fallback for anything coffee
/// shop-shaped.
IconData categoryIcon(String category) {
  final c = category.toLowerCase();
  if (c.contains('tea')) return Icons.emoji_food_beverage;
  if (c.contains('frapp') || c.contains('smoothie') || c.contains('shake')) {
    return Icons.icecream;
  }
  if (c.contains('pastry') ||
      c.contains('cake') ||
      c.contains('cookie') ||
      c.contains('bake')) {
    return Icons.cookie;
  }
  if (c.contains('sandwich') || c.contains('toast') || c.contains('food')) {
    return Icons.lunch_dining;
  }
  if (c.contains('juice') || c.contains('soda') || c.contains('soft drink')) {
    return Icons.local_bar;
  }
  if (c.contains('chocolate') || c.contains('cocoa')) return Icons.icecream_outlined;
  if (c.contains('milk')) return Icons.icecream_outlined;
  // Latte, Espresso, Americano, Cappuccino, "Coffee", or anything unmatched.
  return Icons.local_cafe;
}

/// itemIds with a real cropped product photo bundled locally
/// (`assets/menu/items/<itemId>.png`) — each cropped, upscaled, and
/// lightly sharpened from the actual product photography on the
/// physical menu board (`assets/menu/copei_menu.jpg`), not a generic
/// icon. Covers every item the board itself photographs; the
/// flavor-variant line items it only lists as text (Latte Selections,
/// Matcha Range, etc.) have no photo of their own on the board, so they
/// fall back to [categoryIcon] via [itemPhotoAsset] returning null.
///
/// Keyed by the itemId scheme from the starter data in
/// `setup-instructions/03-google-sheets-workbook-setup.md` — a real
/// deployment's `MenuItems` sheet only gets these exact photos if its
/// itemId values match that starter data (or are renamed to match).
const _itemsWithPhotos = {
  'latte',
  'latte-gula-anau',
  'jazmin-razmin',
  'matcha-latte',
  'matcha-blueberry',
  'matcha-banana',
  'matcha-coffee',
  'citrus-coffee',
  'yuzu-coffee',
  'peach-coffee',
  'florist-black',
  'chocolate',
  'black-forest',
  'monkey-business',
  'white-coffee',
  'spanish-latte',
  'iced-peach-tea',
  'iced-grenadine-tea',
  'iced-yuzu-tea',
  'iced-jasmine-tea',
  'blue-curacao',
  'grenadine-soda',
  'yuzu-soda',
};

/// The bundled product-photo asset path for [itemId], or null if this
/// item has no real photo (see [_itemsWithPhotos]) — callers should fall
/// back to [categoryIcon] in that case.
String? itemPhotoAsset(String itemId) {
  if (!_itemsWithPhotos.contains(itemId)) return null;
  return 'assets/menu/items/$itemId.png';
}

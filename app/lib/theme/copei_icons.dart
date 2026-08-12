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

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/copei_icons.dart';

/// A soft gradient circle with a category-matched icon — stands in for
/// menu item photography (none exists in this repo) on menu cards, cart
/// lines, and order summaries so every row still has a recognizable,
/// on-brand visual anchor instead of empty space.
class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({super.key, required this.category, this.size = 52});

  final String category;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [AppColors.amberPale, AppColors.amberLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Icon(categoryIcon(category), color: AppColors.roast, size: size * 0.5),
    );
  }
}

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/copei_icons.dart';

/// The visual anchor for a menu item on cards, cart lines, and item
/// detail: the real cropped product photo when one exists for
/// [itemId] (see [itemPhotoAsset]), falling back to a soft gradient
/// circle with a category-matched icon otherwise (the flavor-variant
/// line items the menu board only prices as text, with no photo of
/// their own).
class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({
    super.key,
    required this.category,
    this.itemId,
    this.size = 52,
  });

  final String category;
  final String? itemId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final photo = itemId == null ? null : itemPhotoAsset(itemId!);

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
      child: photo == null
          ? Icon(categoryIcon(category), color: AppColors.roast, size: size * 0.5)
          : ClipOval(
              child: Image.asset(
                photo,
                width: size,
                height: size,
                fit: BoxFit.cover,
              ),
            ),
    );
  }
}

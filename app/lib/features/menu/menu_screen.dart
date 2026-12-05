import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/currency.dart';
import '../../core/widgets/category_avatar.dart';
import '../../core/widgets/edge_fade_scroller.dart';
import '../../core/widgets/empty_state.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import 'item_detail_screen.dart';
import 'menu_models.dart';
import 'menu_providers.dart';

/// The menu: category chips that stay pinned at the top, over the drink
/// cards. [header] slivers (the home hero) scroll away above the chips,
/// so the drinks get the screen once the customer starts browsing.
class MenuScreen extends ConsumerStatefulWidget {
  const MenuScreen({super.key, this.header = const []});

  final List<Widget> header;

  @override
  ConsumerState<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends ConsumerState<MenuScreen> {
  String? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final byCategory = ref.watch(menuByCategoryProvider);
    final l10n = AppLocalizations.of(context)!;

    if (byCategory.isEmpty) {
      return CustomScrollView(
        slivers: [
          ...widget.header,
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: Icons.coffee_maker_outlined,
              title: l10n.menuEmptyTitle,
              subtitle: l10n.menuEmptySubtitle,
            ),
          ),
        ],
      );
    }
    final categories = byCategory.keys.toList();
    final selected = categories.contains(_selectedCategory) ? _selectedCategory : null;
    final visibleCategories =
        selected == null ? categories : categories.where((c) => c == selected).toList();

    return CustomScrollView(
      slivers: [
        ...widget.header,
        SliverPersistentHeader(
          pinned: true,
          delegate: _PinnedChips(
            child: EdgeFadeScroller(
              children: [
                ChoiceChip(
                  label: Text(l10n.menuCategoryAll),
                  selected: selected == null,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _selectedCategory = null),
                ),
                for (final category in categories)
                  ChoiceChip(
                    label: Text(category),
                    selected: selected == category,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _selectedCategory = category),
                  ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          sliver: SliverList.list(
            children: [
              for (final category in visibleCategories) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 10, top: 8),
                  child: Text(
                    category,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 20),
                  ),
                ),
                for (final item in byCategory[category]!) _MenuItemCard(item: item),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Keeps the category chips at the top while the menu scrolls under them.
class _PinnedChips extends SliverPersistentHeaderDelegate {
  const _PinnedChips({required this.child});

  final Widget child;

  static const double _height = 60;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.cream,
        border: overlapsContent || shrinkOffset > 0
            ? const Border(bottom: BorderSide(color: AppColors.outline))
            : null,
      ),
      child: Center(child: child),
    );
  }

  @override
  bool shouldRebuild(_PinnedChips oldDelegate) => oldDelegate.child != child;
}

class _MenuItemCard extends StatelessWidget {
  const _MenuItemCard({required this.item});

  final MenuItem item;

  @override
  Widget build(BuildContext context) {
    final price = item.startingPrice;
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => ItemDetailScreen(item: item)),
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.outline),
            ),
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                CategoryAvatar(category: item.category, itemId: item.itemId),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // The name is what's being bought: it gets the full
                      // width and can wrap, instead of being cut off by
                      // the badge.
                      Text(
                        item.name,
                        style: Theme.of(context).textTheme.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (item.description.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          item.description,
                          style: Theme.of(context).textTheme.bodyMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (item.badge != null) ...[
                        const SizedBox(height: 6),
                        _BadgeRibbon(label: item.badge!),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (price != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.amberPale,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      item.hasPriceRange ? l10n.menuPriceFrom(formatMyr(price)) : formatMyr(price),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.roast,
                        fontSize: 13,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BadgeRibbon extends StatelessWidget {
  const _BadgeRibbon({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        // redDark, not red — white text on plain red is only 3.9:1, short
        // of WCAG AA's 4.5:1 for text this small (10.5px).
        color: AppColors.redDark,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

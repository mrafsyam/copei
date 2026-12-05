import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/currency.dart';
import '../../core/widgets/category_avatar.dart';
import '../../core/widgets/empty_state.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import 'item_detail_screen.dart';
import 'menu_models.dart';
import 'menu_providers.dart';

/// The menu: category chips pinned at the top, drinks below. Anything in
/// [header] (the home greeting and order banner) scrolls away with the
/// list, so the drinks get the whole screen once the customer scrolls.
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
      return EmptyState(
        icon: Icons.coffee_maker_outlined,
        title: l10n.menuEmptyTitle,
        subtitle: l10n.menuEmptySubtitle,
      );
    }
    final categories = byCategory.keys.toList();
    final selected = categories.contains(_selectedCategory) ? _selectedCategory : null;
    final visibleCategories =
        selected == null ? categories : categories.where((c) => c == selected);

    return CustomScrollView(
      slivers: [
        if (widget.header.isNotEmpty)
          SliverToBoxAdapter(child: Column(children: widget.header)),
        SliverPersistentHeader(
          pinned: true,
          delegate: _PinnedChips(
            child: _CategoryChipRow(
              categories: categories,
              selected: selected,
              allLabel: l10n.menuCategoryAll,
              onSelect: (category) => setState(() => _selectedCategory = category),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          sliver: SliverList.list(
            children: [
              for (final category in visibleCategories) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 10, top: 4),
                  child: Text(
                    category,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontSize: 20,
                    ),
                  ),
                ),
                for (final item in byCategory[category]!) _MenuItemCard(item: item),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PinnedChips extends SliverPersistentHeaderDelegate {
  const _PinnedChips({required this.child});

  final Widget child;

  static const _height = 56.0;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Material(
      color: AppColors.cream,
      elevation: overlapsContent || shrinkOffset > 0 ? 1 : 0,
      child: child,
    );
  }

  @override
  bool shouldRebuild(_PinnedChips oldDelegate) => oldDelegate.child != child;
}

class _CategoryChipRow extends StatelessWidget {
  const _CategoryChipRow({
    required this.categories,
    required this.selected,
    required this.allLabel,
    required this.onSelect,
  });

  final List<String> categories;
  final String? selected;
  final String allLabel;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    // Fade out the right edge, so it's clear more categories scroll in.
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => const LinearGradient(
        colors: [Colors.black, Colors.black, Colors.transparent],
        stops: [0, 0.85, 1],
      ).createShader(bounds),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 40, 8),
        children: [
          _CategoryChip(
            label: allLabel,
            selected: selected == null,
            onTap: () => onSelect(null),
          ),
          for (final category in categories)
            _CategoryChip(
              label: category,
              selected: selected == category,
              onTap: () => onSelect(category),
            ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
      ),
    );
  }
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
                      // The badge sits inline after the name, and long names
                      // wrap to a second line instead of being cut off.
                      Text.rich(
                        TextSpan(
                          text: item.name,
                          children: [
                            if (item.badge != null)
                              WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 6),
                                  child: _BadgeRibbon(label: item.badge!),
                                ),
                              ),
                          ],
                        ),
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

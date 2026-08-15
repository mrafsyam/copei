import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/currency.dart';
import '../../core/widgets/category_avatar.dart';
import '../../core/widgets/empty_state.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../theme/app_colors.dart';
import 'item_detail_screen.dart';
import 'menu_models.dart';
import 'menu_providers.dart';

class MenuScreen extends ConsumerStatefulWidget {
  const MenuScreen({super.key});

  @override
  ConsumerState<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends ConsumerState<MenuScreen> {
  String? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final menuAsync = ref.watch(menuByCategoryProvider);
    final l10n = AppLocalizations.of(context)!;

    return menuAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(l10n.menuLoadError(error.toString()), textAlign: TextAlign.center),
        ),
      ),
      data: (result) {
        final byCategory = result.categories;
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

        return Column(
          children: [
            if (result.source == MenuSource.cache)
              _StaleMenuBanner(cachedAt: result.cachedAt),
            if (result.source == MenuSource.dummy) const _DummyMenuBanner(),
            _CategoryChipRow(
              categories: categories,
              selected: selected,
              allLabel: l10n.menuCategoryAll,
              onSelect: (category) => setState(() => _selectedCategory = category),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  const _PromoMenuBanner(),
                  const SizedBox(height: 16),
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
      },
    );
  }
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
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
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

/// Shown above the category chips when the live menu fetch failed and
/// we're falling back to the last successfully cached menu — makes the
/// degraded state visible instead of silently passing off stale prices/
/// availability as current.
class _StaleMenuBanner extends StatelessWidget {
  const _StaleMenuBanner({required this.cachedAt});

  final DateTime? cachedAt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final when = cachedAt == null
        ? null
        : DateFormat('d MMM, h:mm a').format(cachedAt!.toLocal());
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.amberPale,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.amberDark),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off, size: 18, color: AppColors.inkSoft),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              when == null
                  ? l10n.menuStaleBannerNoDate
                  : l10n.menuStaleBannerWithDate(when),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shown when there's no live backend *and* nothing cached yet (most
/// commonly: first run, before `setup-instructions/03`+`04` are done) —
/// falling back to the bundled sample menu (`dummy_menu.dart`) instead of
/// a bare error, but always clearly labeled so real-looking sample prices
/// are never mistaken for live ones.
class _DummyMenuBanner extends StatelessWidget {
  const _DummyMenuBanner();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.amberPale,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.amberDark),
      ),
      child: Row(
        children: [
          const Icon(Icons.visibility_outlined, size: 18, color: AppColors.inkSoft),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.menuDummyBanner,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.inkSoft),
            ),
          ),
        ],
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
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              item.name,
                              style: Theme.of(context).textTheme.titleMedium,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (item.badge != null) ...[
                            const SizedBox(width: 6),
                            _BadgeRibbon(label: item.badge!),
                          ],
                        ],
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
                      formatMyr(price),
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

/// The full printed menu board as a promotional image, shown above the
/// item list. `errorBuilder` collapses it to nothing if the asset is ever
/// missing, so a bad/renamed image can't break the menu screen. Wrapped in
/// a fixed `AspectRatio` (the source photo's actual 2560×1717 ratio) rather
/// than letting `Image` size itself from the decoded frame — inside a
/// `ListView`, height is otherwise unconstrained until decode completes, so
/// the banner's height (and therefore everything below it) would jump
/// around, and any list items further down than the viewport + cache
/// extent at that moment wouldn't even be built yet.
class _PromoMenuBanner extends StatelessWidget {
  const _PromoMenuBanner();

  // A fixed strip height, not the source photo's full (very tall, ~3:2
  // portrait) aspect ratio — this is a decorative teaser above the item
  // list, not a full reproduction of the board, and letting it claim the
  // photo's native height would push most of the actual menu below the
  // fold on a typical phone screen.
  static const _height = 160.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _height,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.outline),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(19),
          child: Image.asset(
            'assets/menu/copei_menu.jpg',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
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

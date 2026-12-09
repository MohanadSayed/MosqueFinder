import 'package:flutter/material.dart';
import 'package:mosquefinder_app/domain/entities/mosque.dart' show MosqueSize;
import 'package:mosquefinder_app/ui/features/mosque_discovery/view_models/mosque_view_model.dart'
    show MosqueViewModel;
import 'package:mosquefinder_app/ui/shared/constants.dart';

/// Horizontal scrollable quick-filter chips synchronized with [MosqueViewModel].
class FilterChipsRow extends StatelessWidget {
  final MosqueViewModel viewModel;
  final bool elevatedCards;

  const FilterChipsRow({
    super.key,
    required this.viewModel,
    this.elevatedCards = false,
  });

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    String t(String en, String ar) => isAr ? ar : en;

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final filter = viewModel.filter;

        return SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              if (filter.isActive) ...[
                ActionChip(
                  elevation: elevatedCards ? 2 : 0,
                  backgroundColor: isDark
                      ? const Color(0xFF2B1C1C)
                      : Colors.red.shade50,
                  side: BorderSide(
                    color: Colors.red.withValues(alpha: 0.35),
                    width: 0.8,
                  ),
                  avatar: Icon(
                    Icons.close,
                    size: 15,
                    color: Colors.red.shade400,
                  ),
                  label: Text(
                    t(
                      'Clear (${filter.activeCount})',
                      'مسح (${filter.activeCount})',
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.red.shade400,
                    ),
                  ),
                  onPressed: viewModel.clearFilters,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: const VisualDensity(
                    horizontal: -1,
                    vertical: -1,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              _QuickFilterChip(
                label: t('Large', 'كبير'),
                dotColor: Colors.red.shade700,
                selected: viewModel.isLargeFilterActive,
                elevatedCards: elevatedCards,
                onTap: () => viewModel.toggleSizeFilter(MosqueSize.large),
              ),
              const SizedBox(width: 8),
              _QuickFilterChip(
                label: t('Medium', 'متوسط'),
                dotColor: Colors.orange.shade800,
                selected: viewModel.isMediumFilterActive,
                elevatedCards: elevatedCards,
                onTap: () => viewModel.toggleSizeFilter(MosqueSize.medium),
              ),
              const SizedBox(width: 8),
              _QuickFilterChip(
                label: t('Small', 'صغير'),
                dotColor: Colors.green.shade700,
                selected: viewModel.isSmallFilterActive,
                elevatedCards: elevatedCards,
                onTap: () => viewModel.toggleSizeFilter(MosqueSize.small),
              ),
              const SizedBox(width: 8),
              _QuickFilterChip(
                label: t('Saved', 'المفضلة'),
                icon: Icons.favorite,
                selected: viewModel.isFavoritesOnlyActive,
                elevatedCards: elevatedCards,
                onTap: viewModel.toggleFavoritesOnly,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _QuickFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool elevatedCards;
  final VoidCallback onTap;
  final Color? dotColor;
  final IconData? icon;

  const _QuickFilterChip({
    required this.label,
    required this.selected,
    required this.elevatedCards,
    required this.onTap,
    this.dotColor,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final unselectedBg = elevatedCards
        ? (isDark ? const Color(0xFF1A251F) : Colors.white)
        : null;

    return FilterChip(
      elevation: elevatedCards && !selected ? 2 : 0,
      backgroundColor: unselectedBg,
      side: BorderSide(
        color: selected
            ? AppConstants.primary
            : (isDark ? const Color(0xFF2E4337) : AppConstants.border),
        width: selected ? 1 : 0.7,
      ),
      avatar: dotColor != null
          ? Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: selected ? Colors.white : dotColor,
                shape: BoxShape.circle,
              ),
            )
          : (icon != null
                ? Icon(
                    icon,
                    size: 15,
                    color: selected ? Colors.white : AppConstants.primary,
                  )
                : null),
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppConstants.primary,
      checkmarkColor: Colors.white,
      showCheckmark: dotColor == null && icon == null,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: const VisualDensity(horizontal: -1, vertical: -1),
      labelStyle: TextStyle(
        fontSize: 12,
        color: selected ? Colors.white : theme.colorScheme.onSurface,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
      ),
    );
  }
}

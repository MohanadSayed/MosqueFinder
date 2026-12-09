import 'package:flutter/material.dart';
import 'package:mosquefinder_app/ui/features/mosque_discovery/view_models/mosque_view_model.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';
import 'package:mosquefinder_app/ui/shared/widgets/filter_chips.dart';
import 'package:mosquefinder_app/ui/shared/widgets/mosque_filter_sheet.dart';

/// Floating search bar, quick filter chips, and status banners over the map.
class MapSearchHeader extends StatelessWidget {
  final TextEditingController searchController;
  final MosqueViewModel viewModel;
  final bool hasVisibleMosques;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;

  const MapSearchHeader({
    super.key,
    required this.searchController,
    required this.viewModel,
    required this.hasVisibleMosques,
    required this.onSearchChanged,
    required this.onClearSearch,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final cardBorderColor = isDark
        ? const Color(0xFF2A3E33)
        : AppConstants.border;

    return Positioned(
      top: MediaQuery.of(context).padding.top + 8,
      left: 0,
      right: 0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Card(
              elevation: 4,
              shadowColor: Colors.black26,
              color: theme.cardTheme.color ?? theme.colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: cardBorderColor, width: 0.5),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: searchController,
                      style: TextStyle(color: theme.colorScheme.onSurface),
                      decoration: InputDecoration(
                        hintText: isAr
                            ? 'ابحث عن مساجد في مصر...'
                            : 'Search mosques in Egypt...',
                        hintStyle: TextStyle(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.55,
                          ),
                        ),
                        prefixIcon: Icon(
                          Icons.search,
                          color: theme.colorScheme.primary,
                        ),
                        suffixIcon: searchController.text.isNotEmpty
                            ? IconButton(
                                icon: Icon(
                                  Icons.clear,
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: 0.6,
                                  ),
                                ),
                                onPressed: onClearSearch,
                              )
                            : null,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        fillColor: Colors.transparent,
                        filled: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                      onChanged: onSearchChanged,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: MosqueFilterButton(viewModel: viewModel),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          FilterChipsRow(viewModel: viewModel, elevatedCards: true),
          if (!hasVisibleMosques &&
              viewModel.filter.isActive &&
              !viewModel.isLoading)
            _EmptyFilterBanner(
              isAr: isAr,
              borderColor: cardBorderColor,
              onReset: viewModel.clearFilters,
            ),
          if (viewModel.errorMessage != null)
            _OfflineCacheBanner(
              isDark: isDark,
              onRetry: viewModel.fetchNearbyMosques,
            ),
        ],
      ),
    );
  }
}

class _EmptyFilterBanner extends StatelessWidget {
  final bool isAr;
  final Color borderColor;
  final VoidCallback onReset;

  const _EmptyFilterBanner({
    required this.isAr,
    required this.borderColor,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Material(
        elevation: 3,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: theme.cardTheme.color ?? theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Icon(
                Icons.filter_alt_off,
                size: 18,
                color: Colors.orange.shade700,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isAr
                      ? 'لا توجد مساجد تطابق الفلاتر المختارة'
                      : 'No mosques match your selected filters',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              TextButton(
                onPressed: onReset,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(isAr ? 'مسح' : 'Reset'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OfflineCacheBanner extends StatelessWidget {
  final bool isDark;
  final VoidCallback onRetry;

  const _OfflineCacheBanner({required this.isDark, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Material(
        elevation: 2,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF2A2016) : Colors.orange.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? Colors.orange.shade800 : Colors.orange.shade200,
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.wifi_off, color: Colors.orange.shade700, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Showing cached mosque data — live data unavailable',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, size: 18),
                onPressed: onRetry,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

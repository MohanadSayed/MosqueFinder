import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';
import 'package:mosquefinder_app/ui/shared/widgets/loading_widget.dart';
import 'package:mosquefinder_app/ui/shared/widgets/mosque_card.dart';
import 'package:mosquefinder_app/ui/shared/widgets/filter_chips.dart';
import 'package:mosquefinder_app/ui/shared/widgets/mosque_filter_sheet.dart';
import 'package:mosquefinder_app/ui/screens/mosque_details/mosque_details_screen.dart';
import 'package:mosquefinder_app/ui/features/mosque_discovery/view_models/mosque_view_model.dart';
import 'package:mosquefinder_app/l10n/app_localizations.dart';

class SearchScreen extends StatefulWidget {
  final MosqueViewModel viewModel;

  const SearchScreen({super.key, required this.viewModel});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounceTimer;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 400), () {
      widget.viewModel.searchMosques(query);
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Search bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: l10n.searchMosques,
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchController.clear();
                                  widget.viewModel.searchMosques('');
                                  setState(() {});
                                },
                              )
                            : null,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppConstants.border,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppConstants.primary,
                            width: 2,
                          ),
                        ),
                      ),
                      onChanged: (v) {
                        _onSearchChanged(v);
                        setState(() {});
                      },
                      onSubmitted: (v) => widget.viewModel.searchMosques(v),
                    ),
                  ),
                  const SizedBox(width: 8),
                  MosqueFilterButton(viewModel: widget.viewModel),
                ],
              ),
            ),

            // Quick filter chips row synchronized with MosqueViewModel
            FilterChipsRow(viewModel: widget.viewModel),
            const SizedBox(height: 6),

            Expanded(
              child: ListenableBuilder(
                listenable: widget.viewModel,
                builder: (context, _) {
                  if (widget.viewModel.isLoading) {
                    return const Center(child: LoadingWidget());
                  }

                  if (widget.viewModel.errorMessage != null) {
                    return AppErrorWidget(
                      message: widget.viewModel.errorMessage!,
                      onRetry: () => widget.viewModel.searchMosques(
                        _searchController.text,
                      ),
                    );
                  }

                  final results = widget.viewModel.mosques;
                  if (results.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            EmptyStateWidget(
                              icon: Icons.search_off,
                              title: isAr
                                  ? 'لا توجد مساجد مطابقة'
                                  : 'No mosques found',
                              subtitle: widget.viewModel.filter.isActive
                                  ? (isAr
                                        ? 'جرّب تعديل الفلاتر أو مسحها لعرض المزيد.'
                                        : 'Try adjusting or clearing your filters.')
                                  : (isAr
                                        ? 'جرّب البحث باسم مسجد أو منطقة أخرى.'
                                        : 'Try searching another mosque name or area.'),
                            ),
                            if (widget.viewModel.filter.isActive)
                              ElevatedButton.icon(
                                onPressed: widget.viewModel.clearFilters,
                                icon: const Icon(
                                  Icons.filter_alt_off,
                                  size: 18,
                                ),
                                label: Text(
                                  isAr ? 'مسح كل الفلاتر' : 'Clear All Filters',
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  }

                  final sortLabel =
                      widget.viewModel.filter.sortBy == MosqueSortBy.name
                          ? (isAr ? 'الاسم أ-ي' : 'Name A-Z')
                          : (isAr ? 'الأقرب' : 'Nearest');

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isAr
                                  ? 'عرض ${results.length} مسجد'
                                  : 'Showing ${results.length} mosques',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onSurface.withValues(
                                  alpha: 0.65,
                                ),
                              ),
                            ),
                            Text(
                              isAr
                                  ? 'الترتيب: $sortLabel'
                                  : 'Sorted by: $sortLabel',
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.colorScheme.onSurface.withValues(
                                  alpha: 0.6,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                          itemCount: results.length,
                          itemBuilder: (context, index) {
                            final mosque = results[index];
                            return MosqueCard(
                              mosque: mosque,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => MosqueDetailsScreen(
                                    mosque: mosque,
                                    viewModel: widget.viewModel,
                                  ),
                                ),
                              ),
                              onToggleFavorite: () =>
                                  widget.viewModel.toggleFavorite(mosque),
                              isFavorite: widget.viewModel.isFavorite(
                                mosque.id,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Reusable empty state widget
class EmptyStateWidget extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 64,
              color: AppConstants.primary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 14,
                color: AppConstants.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// Reusable error widget
class AppErrorWidget extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const AppErrorWidget({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.orange),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppConstants.primary,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

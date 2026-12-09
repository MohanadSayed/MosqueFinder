import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mosquefinder_app/l10n/app_localizations.dart';
import 'package:mosquefinder_app/ui/features/mosque_discovery/view_models/mosque_view_model.dart';
import 'package:mosquefinder_app/ui/screens/mosque_details/mosque_details_screen.dart';
import 'package:mosquefinder_app/ui/shared/widgets/filter_chips.dart';
import 'package:mosquefinder_app/ui/shared/widgets/loading_widget.dart';
import 'package:mosquefinder_app/ui/shared/widgets/mosque_card.dart';
import 'package:mosquefinder_app/ui/shared/widgets/mosque_filter_sheet.dart';

/// Debounced mosque search tab with synchronized filter chips and list results.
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
    setState(() {});
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 400), () {
      widget.viewModel.searchMosques(query);
    });
  }

  void _clearSearch() {
    _searchController.clear();
    widget.viewModel.searchMosques('');
    setState(() {});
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
            _buildSearchHeader(l10n),
            FilterChipsRow(viewModel: widget.viewModel),
            const SizedBox(height: 6),
            Expanded(
              child: ListenableBuilder(
                listenable: widget.viewModel,
                builder: (context, _) => _buildBody(theme, isAr),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchHeader(AppLocalizations l10n) {
    return Padding(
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
                        onPressed: _clearSearch,
                      )
                    : null,
              ),
              onChanged: _onSearchChanged,
              onSubmitted: widget.viewModel.searchMosques,
            ),
          ),
          const SizedBox(width: 8),
          MosqueFilterButton(viewModel: widget.viewModel),
        ],
      ),
    );
  }

  Widget _buildBody(ThemeData theme, bool isAr) {
    if (widget.viewModel.isLoading) {
      return const Center(child: LoadingWidget());
    }

    if (widget.viewModel.errorMessage != null) {
      return AppErrorWidget(
        message: widget.viewModel.errorMessage!,
        onRetry: () => widget.viewModel.searchMosques(_searchController.text),
      );
    }

    final results = widget.viewModel.mosques;
    if (results.isEmpty) {
      final hasFilters = widget.viewModel.filter.isActive;
      return EmptyStateWidget(
        icon: Icons.search_off,
        title: isAr ? 'لا توجد مساجد مطابقة' : 'No mosques found',
        subtitle: hasFilters
            ? (isAr
                  ? 'جرّب تعديل الفلاتر أو مسحها لعرض المزيد.'
                  : 'Try adjusting or clearing your filters.')
            : (isAr
                  ? 'جرّب البحث باسم مسجد أو منطقة أخرى.'
                  : 'Try searching another mosque name or area.'),
        action: hasFilters
            ? ElevatedButton.icon(
                onPressed: widget.viewModel.clearFilters,
                icon: const Icon(Icons.filter_alt_off, size: 18),
                label: Text(isAr ? 'مسح كل الفلاتر' : 'Clear All Filters'),
              )
            : null,
      );
    }

    final sortLabel = widget.viewModel.filter.sortBy == MosqueSortBy.name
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
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
              Text(
                isAr ? 'الترتيب: $sortLabel' : 'Sorted by: $sortLabel',
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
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
                onToggleFavorite: () => widget.viewModel.toggleFavorite(mosque),
                isFavorite: widget.viewModel.isFavorite(mosque.id),
              );
            },
          ),
        ),
      ],
    );
  }
}

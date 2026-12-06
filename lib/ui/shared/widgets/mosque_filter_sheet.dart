import 'package:flutter/material.dart';
import 'package:mosquefinder_app/domain/entities/mosque.dart';
import 'package:mosquefinder_app/ui/features/mosque_discovery/view_models/mosque_view_model.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';

/// Opens the unified mosque filter bottom sheet.
Future<void> showMosqueFilterSheet(
  BuildContext context,
  MosqueViewModel viewModel,
) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => MosqueFilterSheet(viewModel: viewModel),
  );
}

/// Filter icon button displaying an active-count badge when filters are applied.
class MosqueFilterButton extends StatelessWidget {
  final MosqueViewModel viewModel;

  const MosqueFilterButton({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final count = viewModel.filter.activeCount;
        final isActive = count > 0;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              icon: Icon(
                Icons.tune,
                color: isActive ? Colors.white : AppConstants.primary,
              ),
              tooltip: Localizations.localeOf(context).languageCode == 'ar'
                  ? 'تصفية المساجد'
                  : 'Filter Mosques',
              onPressed: () => showMosqueFilterSheet(context, viewModel),
              style: IconButton.styleFrom(
                backgroundColor: isActive
                    ? AppConstants.primary
                    : AppConstants.primary.withValues(alpha: 0.1),
                fixedSize: const Size(40, 40),
              ),
            ),
            if (isActive)
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade700,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: Center(
                    child: Text(
                      '$count',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class MosqueFilterSheet extends StatefulWidget {
  final MosqueViewModel viewModel;

  const MosqueFilterSheet({super.key, required this.viewModel});

  @override
  State<MosqueFilterSheet> createState() => _MosqueFilterSheetState();
}

class _MosqueFilterSheetState extends State<MosqueFilterSheet> {
  late MosqueFilter _draft;

  static const List<double?> _proximityOptions = [
    null,
    1.0,
    3.0,
    5.0,
    10.0,
    20.0,
  ];

  @override
  void initState() {
    super.initState();
    _draft = widget.viewModel.filter;
  }

  bool get _isAr => Localizations.localeOf(context).languageCode == 'ar';

  String _t(String en, String ar) => _isAr ? ar : en;

  String _distanceLabel(double? km) {
    if (km == null) return _t('Any', 'الكل');
    final intVal = km.toInt();
    return _isAr ? '$intVal كم' : '$intVal km';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final matchCount = widget.viewModel.previewFilterCount(_draft);
    final maxHeight = MediaQuery.of(context).size.height * 0.85;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppConstants.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.tune,
                      size: 20,
                      color: AppConstants.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _t('Filter Mosques', 'تصفية المساجد'),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: matchCount > 0
                          ? AppConstants.primary.withValues(alpha: 0.14)
                          : Colors.orange.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _isAr ? '$matchCount مسجد' : '$matchCount found',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: matchCount > 0
                            ? (isDark
                                  ? AppConstants.darkPrimary
                                  : AppConstants.primary)
                            : Colors.orange.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Distance reference indicator
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: widget.viewModel.hasUserLocation
                            ? AppConstants.primary.withValues(alpha: 0.1)
                            : theme.colorScheme.onSurface.withValues(
                                alpha: 0.06,
                              ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            widget.viewModel.hasUserLocation
                                ? Icons.my_location
                                : Icons.location_searching,
                            size: 16,
                            color: widget.viewModel.hasUserLocation
                                ? AppConstants.primary
                                : theme.colorScheme.onSurface.withValues(
                                    alpha: 0.65,
                                  ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              widget.viewModel.hasUserLocation
                                  ? _t(
                                      'Distances from your current GPS location',
                                      'المسافات محسوبة بدقة من موقعك الحالي',
                                    )
                                  : _t(
                                      'Using Cairo center • Tap My Location for GPS distances',
                                      'يتم القياس من مركز القاهرة • اضغط زر الموقع للدقة',
                                    ),
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.colorScheme.onSurface.withValues(
                                  alpha: 0.78,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),
                    _sectionTitle(
                      theme,
                      _t('Distance Radius', 'نطاق المسافة'),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _proximityOptions.map((km) {
                        final selected = km == null
                            ? _draft.proximity == null
                            : _draft.proximity == km;
                        return _buildChoiceChip(
                          theme: theme,
                          label: _distanceLabel(km),
                          selected: selected,
                          onTap: () => setState(() {
                            _draft = _draft.copyWith(
                              proximity: km,
                              clearProximity: km == null,
                            );
                          }),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 20),
                    _sectionTitle(
                      theme,
                      _t('Mosque Size (multi-select)', 'حجم المسجد'),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildChoiceChip(
                          theme: theme,
                          label: _t('All', 'الكل'),
                          selected: _draft.sizes.isEmpty,
                          onTap: () => setState(() {
                            _draft = _draft.copyWith(sizes: const {});
                          }),
                        ),
                        _buildSizeChip(
                          theme: theme,
                          size: MosqueSize.large,
                          label: _t('Large', 'كبير'),
                          dotColor: Colors.red.shade700,
                        ),
                        _buildSizeChip(
                          theme: theme,
                          size: MosqueSize.medium,
                          label: _t('Medium', 'متوسط'),
                          dotColor: Colors.orange.shade800,
                        ),
                        _buildSizeChip(
                          theme: theme,
                          size: MosqueSize.small,
                          label: _t('Small', 'صغير'),
                          dotColor: Colors.green.shade700,
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),
                    _sectionTitle(
                      theme,
                      _t('Features & Saved', 'المزايا والمفضلة'),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildChoiceChip(
                          theme: theme,
                          label: _t('Favorites Only', 'المفضلة فقط'),
                          icon: Icons.favorite,
                          selected: _draft.favoritesOnly,
                          onTap: () => setState(() {
                            _draft = _draft.copyWith(
                              favoritesOnly: !_draft.favoritesOnly,
                            );
                          }),
                        ),
                        _buildFacilityChip(
                          theme: theme,
                          facilityKey: 'Wheelchair Access',
                          label: _t('Wheelchair Access', 'مناسب لذوي الهمم'),
                          icon: Icons.accessible,
                        ),
                        _buildFacilityChip(
                          theme: theme,
                          facilityKey: 'Parking',
                          label: _t('Parking', 'موقف سيارات'),
                          icon: Icons.local_parking,
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),
                    _sectionTitle(theme, _t('Sort By', 'ترتيب حسب')),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildChoiceChip(
                          theme: theme,
                          label: _t('Nearest first', 'الأقرب مسافة'),
                          icon: Icons.near_me,
                          selected: _draft.sortBy == MosqueSortBy.nearest,
                          onTap: () => setState(() {
                            _draft = _draft.copyWith(
                              sortBy: MosqueSortBy.nearest,
                            );
                          }),
                        ),
                        _buildChoiceChip(
                          theme: theme,
                          label: _t('Name (A-Z)', 'الاسم أ-ي'),
                          icon: Icons.sort_by_alpha,
                          selected: _draft.sortBy == MosqueSortBy.name,
                          onTap: () => setState(() {
                            _draft = _draft.copyWith(sortBy: MosqueSortBy.name);
                          }),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Row(
                children: [
                  OutlinedButton(
                    onPressed: _draft.isActive
                        ? () => setState(() => _draft = const MosqueFilter())
                        : null,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(_t('Clear All', 'مسح الكل')),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        widget.viewModel.applyFilter(_draft);
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppConstants.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        _isAr
                            ? 'تطبيق ($matchCount مسجد)'
                            : 'Apply ($matchCount)',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(ThemeData theme, String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
        color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
      ),
    );
  }

  Widget _buildSizeChip({
    required ThemeData theme,
    required MosqueSize size,
    required String label,
    required Color dotColor,
  }) {
    final selected = _draft.sizes.contains(size);
    return FilterChip(
      avatar: Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: selected ? Colors.white : dotColor,
          shape: BoxShape.circle,
        ),
      ),
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() {
        final next = Set<MosqueSize>.from(_draft.sizes);
        if (!next.add(size)) {
          next.remove(size);
        }
        _draft = _draft.copyWith(sizes: next);
      }),
      selectedColor: AppConstants.primary,
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        color: selected ? Colors.white : theme.colorScheme.onSurface,
        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }

  Widget _buildFacilityChip({
    required ThemeData theme,
    required String facilityKey,
    required String label,
    required IconData icon,
  }) {
    final selected = _draft.facilities.contains(facilityKey);
    return _buildChoiceChip(
      theme: theme,
      label: label,
      icon: icon,
      selected: selected,
      onTap: () => setState(() {
        final next = Set<String>.from(_draft.facilities);
        if (!next.add(facilityKey)) {
          next.remove(facilityKey);
        }
        _draft = _draft.copyWith(facilities: next);
      }),
    );
  }

  Widget _buildChoiceChip({
    required ThemeData theme,
    required String label,
    IconData? icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return FilterChip(
      avatar: icon != null
          ? Icon(
              icon,
              size: 16,
              color: selected ? Colors.white : AppConstants.primary,
            )
          : null,
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppConstants.primary,
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        color: selected ? Colors.white : theme.colorScheme.onSurface,
        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
      ),
    );
  }
}

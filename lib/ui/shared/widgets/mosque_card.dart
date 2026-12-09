import 'package:flutter/material.dart';
import 'package:mosquefinder_app/domain/entities/mosque.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';

/// List item card summarizing a mosque's name, address, size badge, distance, and favorite state.
class MosqueCard extends StatelessWidget {
  final Mosque mosque;
  final VoidCallback onTap;
  final VoidCallback? onToggleFavorite;
  final bool isFavorite;

  const MosqueCard({
    super.key,
    required this.mosque,
    required this.onTap,
    this.onToggleFavorite,
    this.isFavorite = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sizeCategory = mosque.sizeLabel;
    final isLarge = mosque.size == MosqueSize.large;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppConstants.primary.withValues(
                    alpha: isDark ? 0.22 : 0.1,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.mosque,
                  color: AppConstants.primary,
                  size: 32,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mosque.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      mosque.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurface.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isLarge
                                ? Colors.deepOrange.withValues(alpha: 0.15)
                                : AppConstants.primaryLight.withValues(
                                    alpha: 0.3,
                                  ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            sizeCategory,
                            style: TextStyle(
                              fontSize: 10,
                              color: isLarge
                                  ? Colors.deepOrange
                                  : (isDark
                                        ? AppConstants.darkPrimary
                                        : AppConstants.primary),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (mosque.distanceKm > 0)
                          Text(
                            '${mosque.distanceKm.toStringAsFixed(1)} km',
                            style: TextStyle(
                              fontSize: 11,
                              color: theme.colorScheme.onSurface.withValues(
                                alpha: 0.6,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (onToggleFavorite != null)
                IconButton(
                  icon: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: isFavorite
                        ? Colors.red
                        : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    size: 22,
                  ),
                  onPressed: onToggleFavorite,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

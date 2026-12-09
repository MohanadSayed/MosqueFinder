import 'package:flutter/material.dart';
import 'package:mosquefinder_app/ui/features/mosque_discovery/view_models/mosque_view_model.dart';
import 'package:mosquefinder_app/ui/screens/home/app_home.dart';
import 'package:mosquefinder_app/ui/screens/mosque_details/mosque_details_screen.dart';
import 'package:mosquefinder_app/ui/shared/constants.dart';
import 'package:mosquefinder_app/ui/shared/widgets/loading_widget.dart';
import 'package:mosquefinder_app/ui/shared/widgets/mosque_card.dart';

/// Displays the signed-in user's (or guest's) saved favorite mosques.
class FavoritesScreen extends StatelessWidget {
  final MosqueViewModel viewModel;

  const FavoritesScreen({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saved Mosques')),
      body: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          final favorites = viewModel.favoriteMosques;
          final favoriteIds = viewModel.favoriteIds;

          if (favoriteIds.isNotEmpty &&
              favorites.isEmpty &&
              viewModel.isLoading) {
            return const Center(
              child: LoadingWidget(message: 'Loading your saved mosques...'),
            );
          }

          if (favorites.isEmpty) {
            return _buildEmptyState(context);
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: favorites.length,
            itemBuilder: (context, index) {
              final mosque = favorites[index];
              return MosqueCard(
                mosque: mosque,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MosqueDetailsScreen(
                      mosque: mosque,
                      viewModel: viewModel,
                    ),
                  ),
                ),
                onToggleFavorite: () => viewModel.toggleFavorite(mosque),
                isFavorite: true,
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppConstants.primaryLight.withValues(
                  alpha: isDark ? 0.22 : 0.2,
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.favorite_border,
                size: 56,
                color: AppConstants.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No saved mosques yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Save your favorite mosques to find them easily later.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const AppHome()),
                  (_) => false,
                );
              },
              icon: const Icon(Icons.map_outlined),
              label: const Text('Browse Mosques'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

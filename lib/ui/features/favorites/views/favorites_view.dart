import 'package:flutter/material.dart';
import 'package:mosquefinder_app/l10n/app_localizations.dart';
import '../../mosque_discovery/view_models/mosque_view_model.dart';
import '../../mosque_details/views/mosque_details_view.dart';

class FavoritesView extends StatelessWidget {
  final MosqueViewModel viewModel;

  const FavoritesView({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.favorites)),
      body: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          final favoriteMosques = viewModel.favoriteMosques;

          if (favoriteMosques.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.favorite_border,
                    size: 64,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No favorite mosques yet',
                    style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: favoriteMosques.length,
            itemBuilder: (context, index) {
              final mosque = favoriteMosques[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  title: Text(
                    mosque.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(mosque.address),
                  trailing: IconButton(
                    icon: const Icon(Icons.favorite, color: Colors.red),
                    onPressed: () => viewModel.toggleFavorite(mosque),
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MosqueDetailsView(
                          mosque: mosque,
                          viewModel: viewModel,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

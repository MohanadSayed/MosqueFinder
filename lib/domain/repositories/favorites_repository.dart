import 'package:mosquefinder_app/domain/entities/mosque.dart';

/// Contract for persisting and syncing a user's favorite mosques.
abstract class FavoritesRepository {
  Future<List<String>> getFavoriteIds();
  Future<List<Mosque>> getFavoriteMosques();
  Future<void> toggleFavorite(String id);
  Future<void> toggleFavoriteMosque(Mosque mosque);
  Future<bool> isFavorite(String id);

  /// Scopes local favorite storage to the signed-in user (or guest when `null`).
  void setCurrentUser(String? userEmail);
}

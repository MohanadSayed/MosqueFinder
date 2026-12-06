import 'package:mosquefinder_app/domain/entities/mosque.dart';

abstract class FavoritesRepository {
  Future<List<String>> getFavoriteIds();
  Future<List<Mosque>> getFavoriteMosques();
  Future<void> toggleFavorite(String id);
  Future<void> toggleFavoriteMosque(Mosque mosque);
  Future<bool> isFavorite(String id);
  void setCurrentUser(String? userEmail);
}

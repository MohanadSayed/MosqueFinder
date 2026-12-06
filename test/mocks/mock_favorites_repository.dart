import 'package:mosquefinder_app/domain/entities/mosque.dart';
import 'package:mosquefinder_app/domain/repositories/favorites_repository.dart';

class MockFavoritesRepository implements FavoritesRepository {
  final List<String> _favorites = [];
  final List<Mosque> _favoriteMosques = [];

  @override
  void setCurrentUser(String? userEmail) {}

  @override
  Future<List<String>> getFavoriteIds() async => _favorites;

  @override
  Future<List<Mosque>> getFavoriteMosques() async => _favoriteMosques;

  @override
  Future<void> toggleFavorite(String id) async {
    if (_favorites.contains(id)) {
      _favorites.remove(id);
      _favoriteMosques.removeWhere((m) => m.id == id);
    } else {
      _favorites.add(id);
    }
  }

  @override
  Future<void> toggleFavoriteMosque(Mosque mosque) async {
    if (_favorites.contains(mosque.id)) {
      _favorites.remove(mosque.id);
      _favoriteMosques.removeWhere((m) => m.id == mosque.id);
    } else {
      _favorites.add(mosque.id);
      _favoriteMosques.add(mosque);
    }
  }

  @override
  Future<bool> isFavorite(String id) async => _favorites.contains(id);
}

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mosquefinder_app/core/config/supabase_config.dart';
import 'package:mosquefinder_app/core/utils/storage_keys.dart';
import 'package:mosquefinder_app/domain/entities/mosque.dart';
import 'package:mosquefinder_app/domain/repositories/favorites_repository.dart';

/// Persists favorite mosques in Supabase (`favorite_mosques`) when signed in,
/// backed by user-scoped SharedPreferences caches for offline fallback & guests.
class FavoritesRepositoryImpl implements FavoritesRepository {
  final SharedPreferences _prefs;
  String? _currentUserEmail;

  FavoritesRepositoryImpl(this._prefs, [this._currentUserEmail]);

  String _userScopedKey(String userPrefix, String guestKey) {
    final email = _currentUserEmail?.trim() ?? '';
    if (email.isEmpty) return guestKey;
    return '$userPrefix${sanitizeEmailKey(email)}';
  }

  String get _storageKey =>
      _userScopedKey('favorites_user_', 'favorite_mosque_ids');

  String get _mosquesCacheKey =>
      _userScopedKey('favorites_mosques_user_', 'favorite_mosque_objects');

  @override
  void setCurrentUser(String? userEmail) {
    _currentUserEmail = userEmail;
  }

  List<Mosque> _readLocalMosques() {
    final rawList = _prefs.getStringList(_mosquesCacheKey) ?? const [];
    final mosques = <Mosque>[];
    for (final raw in rawList) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          mosques.add(Mosque.fromJson(decoded));
        }
      } catch (_) {
        // Skip corrupted cache entry
      }
    }
    return mosques;
  }

  Future<void> _writeLocalMosques(List<Mosque> mosques) async {
    await _prefs.setStringList(
      _mosquesCacheKey,
      mosques.map((m) => jsonEncode(m.toJson())).toList(),
    );
    await _prefs.setStringList(_storageKey, mosques.map((m) => m.id).toList());
  }

  @override
  Future<List<Mosque>> getFavoriteMosques() async {
    final client = SupabaseConfig.clientOrNull;
    final user = client?.auth.currentUser;
    if (client != null && user != null) {
      try {
        final rows = await client
            .from('favorite_mosques')
            .select()
            .eq('user_id', user.id)
            .order('created_at', ascending: false);

        final mosques = (rows as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(Mosque.fromJson)
            .toList();
        await _writeLocalMosques(mosques);
        return mosques;
      } catch (_) {
        // Offline or network failure: fall back to cached mosques
        return _readLocalMosques();
      }
    }

    return _readLocalMosques();
  }

  @override
  Future<List<String>> getFavoriteIds() async {
    final mosques = await getFavoriteMosques();
    if (mosques.isNotEmpty) {
      return mosques.map((m) => m.id).toList();
    }
    return _prefs.getStringList(_storageKey) ?? [];
  }

  @override
  Future<void> toggleFavoriteMosque(Mosque mosque) async {
    var current = _readLocalMosques();
    final client = SupabaseConfig.clientOrNull;
    final user = client?.auth.currentUser;
    if (current.isEmpty && client != null && user != null) {
      current = await getFavoriteMosques();
    }

    final exists = current.any((m) => m.id == mosque.id);
    final updated = List<Mosque>.from(current);
    if (exists) {
      updated.removeWhere((m) => m.id == mosque.id);
    } else {
      updated.insert(0, mosque);
    }

    // Update local cache immediately for snappy UI, then sync to cloud
    await _writeLocalMosques(updated);

    if (client != null && user != null) {
      try {
        if (exists) {
          await client
              .from('favorite_mosques')
              .delete()
              .eq('user_id', user.id)
              .eq('mosque_id', mosque.id);
        } else {
          await client.from('favorite_mosques').upsert({
            'user_id': user.id,
            'mosque_id': mosque.id,
            'name': mosque.name,
            'name_ar': mosque.nameAr,
            'address': mosque.address,
            'latitude': mosque.latitude,
            'longitude': mosque.longitude,
            'phone_number': mosque.phoneNumber,
            'facilities': mosque.facilities,
            'is_open': mosque.isOpen,
          }, onConflict: 'user_id,mosque_id');
        }
      } catch (_) {
        // Retain local change so offline edits are preserved
      }
    }
  }

  @override
  Future<void> toggleFavorite(String id) async {
    final ids = List<String>.from(_prefs.getStringList(_storageKey) ?? []);
    if (ids.contains(id)) {
      ids.remove(id);
      final cached = _readLocalMosques()..removeWhere((m) => m.id == id);
      await _writeLocalMosques(cached);
    } else {
      ids.add(id);
      await _prefs.setStringList(_storageKey, ids);
    }
  }

  @override
  Future<bool> isFavorite(String id) async {
    final ids = await getFavoriteIds();
    return ids.contains(id);
  }
}

import '../../domain/entities/mosque.dart';
import '../../domain/repositories/mosque_repository.dart';
import '../datasources/mosque_datasource.dart';

class MosqueRepositoryImpl implements MosqueRepository {
  final MosqueDatasource _dataSource;

  MosqueRepositoryImpl(this._dataSource);

  @override
  Future<List<Mosque>> getNearbyMosques({
    required double latitude,
    required double longitude,
    double radiusKm = 5.0,
  }) async {
    final models = await _dataSource.getNearbyMosques(
      latitude: latitude,
      longitude: longitude,
      radiusKm: radiusKm,
    );
    return models.map((m) => m.toEntity()).toList();
  }

  @override
  Future<List<Mosque>> searchMosques(String query) async {
    final models = await _dataSource.searchMosques(query);
    return models.map((m) => m.toEntity()).toList();
  }

  @override
  Future<Mosque?> getMosqueById(String id) async {
    final models = await _dataSource.getNearbyMosques(
      latitude: 0,
      longitude: 0,
    );
    try {
      final match = models.firstWhere((m) => m.id == id);
      return match.toEntity();
    } catch (_) {
      return null;
    }
  }
}

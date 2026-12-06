import '../entities/mosque.dart';

abstract class MosqueRepository {
  Future<List<Mosque>> getNearbyMosques({
    required double latitude,
    required double longitude,
    double radiusKm = 5.0,
  });

  Future<List<Mosque>> searchMosques(String query);

  Future<Mosque?> getMosqueById(String id);
}

import 'package:mosquefinder_app/domain/entities/mosque.dart';
import 'package:mosquefinder_app/domain/repositories/mosque_repository.dart';

class GetNearbyMosquesUsecase {
  final MosqueRepository _repository;

  GetNearbyMosquesUsecase(this._repository);

  Future<List<Mosque>> call({
    required double latitude,
    required double longitude,
    double radiusKm = 5.0,
  }) {
    return _repository.getNearbyMosques(
      latitude: latitude,
      longitude: longitude,
      radiusKm: radiusKm,
    );
  }
}

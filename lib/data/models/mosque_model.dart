import '../../domain/entities/mosque.dart';

class MosqueModel {
  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final double distanceKm;
  final bool isOpen;
  final String? phoneNumber;
  final List<String> facilities;

  const MosqueModel({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
    required this.isOpen,
    this.phoneNumber,
    this.facilities = const [],
  });

  factory MosqueModel.fromJson(Map<String, dynamic> json) => MosqueModel(
    id: json['id'] as String,
    name: json['name'] as String,
    address: json['address'] as String,
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    distanceKm: (json['distanceKm'] as num).toDouble(),
    isOpen: json['isOpen'] as bool,
    phoneNumber: json['phoneNumber'] as String?,
    facilities:
        (json['facilities'] as List<dynamic>?)
            ?.map((e) => e as String)
            .toList() ??
        [],
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'address': address,
    'latitude': latitude,
    'longitude': longitude,
    'distanceKm': distanceKm,
    'isOpen': isOpen,
    'phoneNumber': phoneNumber,
    'facilities': facilities,
  };

  Mosque toEntity() => Mosque(
    id: id,
    name: name,
    address: address,
    latitude: latitude,
    longitude: longitude,
    distanceKm: distanceKm,
    isOpen: isOpen,
    phoneNumber: phoneNumber,
    facilities: facilities,
  );

  static MosqueModel fromEntity(Mosque entity) => MosqueModel(
    id: entity.id,
    name: entity.name,
    address: entity.address,
    latitude: entity.latitude,
    longitude: entity.longitude,
    distanceKm: entity.distanceKm,
    isOpen: entity.isOpen,
    phoneNumber: entity.phoneNumber,
    facilities: entity.facilities,
  );
}

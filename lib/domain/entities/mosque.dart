import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

/// Size categories for a mosque.
enum MosqueSize { small, medium, large }

class Mosque extends Equatable {
  final String id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final double distanceKm;
  final bool isOpen;
  final String? phoneNumber;
  final List<String> facilities;
  final String? nameAr;
  final Color? markerColor;

  const Mosque({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
    required this.isOpen,
    this.phoneNumber,
    this.facilities = const [],
    this.nameAr,
    this.markerColor,
  });

  @override
  List<Object?> get props => [
    id,
    name,
    nameAr,
    address,
    latitude,
    longitude,
    distanceKm,
    isOpen,
    phoneNumber,
    facilities,
    markerColor,
  ];

  Mosque copyWith({
    String? id,
    String? name,
    String? address,
    double? latitude,
    double? longitude,
    double? distanceKm,
    bool? isOpen,
    String? phoneNumber,
    List<String>? facilities,
    String? nameAr,
    Color? markerColor,
  }) {
    return Mosque(
      id: id ?? this.id,
      name: name ?? this.name,
      nameAr: nameAr ?? this.nameAr,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      distanceKm: distanceKm ?? this.distanceKm,
      isOpen: isOpen ?? this.isOpen,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      facilities: facilities ?? this.facilities,
      markerColor: markerColor ?? this.markerColor,
    );
  }

  /// Serializes this mosque for local caching.
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'nameAr': nameAr,
    'address': address,
    'latitude': latitude,
    'longitude': longitude,
    'distanceKm': distanceKm,
    'isOpen': isOpen,
    'phoneNumber': phoneNumber,
    'facilities': facilities,
  };

  /// Reconstructs a [Mosque] from local JSON or a Supabase `favorite_mosques` row.
  factory Mosque.fromJson(Map<String, dynamic> json) {
    final rawFacilities = json['facilities'];
    final facilitiesList = rawFacilities is List
        ? rawFacilities.map((e) => e.toString()).toList()
        : const <String>[];

    return Mosque(
      id: (json['mosque_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Unnamed Mosque').toString(),
      nameAr: (json['name_ar'] ?? json['nameAr'])?.toString(),
      address: (json['address'] ?? '').toString(),
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0.0,
      isOpen: (json['is_open'] ?? json['isOpen']) as bool? ?? true,
      phoneNumber: (json['phone_number'] ?? json['phoneNumber'])?.toString(),
      facilities: facilitiesList,
    );
  }

  /// Returns the size category of this mosque based on its facilities.
  String get sizeLabel {
    final sizeText = facilities
        .firstWhere(
          (f) =>
              f.contains('Size:') || f.contains('Large') || f.contains('Small'),
          orElse: () => '',
        )
        .replaceAll('Size: ', '');
    if (sizeText == 'Large') return 'Large';
    if (sizeText == 'Medium') return 'Medium';
    if (sizeText == 'Small') return 'Small';
    return 'Medium';
  }

  /// Convenience getter returning the [MosqueSize] enum for this mosque.
  MosqueSize get size {
    switch (sizeLabel) {
      case 'Large':
        return MosqueSize.large;
      case 'Small':
        return MosqueSize.small;
      default:
        return MosqueSize.medium;
    }
  }
}

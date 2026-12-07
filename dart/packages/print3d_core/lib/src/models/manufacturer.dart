import 'package:meta/meta.dart';

import '../json.dart';

/// A manufacturer of printers, materials or items. Mirrors `Manufacturer`.
@immutable
class Manufacturer {
  const Manufacturer({
    required this.id,
    this.name = '',
    this.debitorNumber = '',
    this.isActive = true,
    this.website = '',
    this.note = '',
    this.countryCode = '',
  });

  factory Manufacturer.fromJson(Json json) => Manufacturer(
    id: readId(json, 'id'),
    name: readString(json, 'name'),
    debitorNumber: readString(json, 'debitorNumber'),
    isActive: readBool(json, 'isActive', true),
    website: readString(json, 'website'),
    note: readString(json, 'note'),
    countryCode: readString(json, 'countryCode'),
  );

  final String id;
  final String name;
  final String debitorNumber;
  final bool isActive;
  final String website;
  final String note;
  final String countryCode;

  Manufacturer copyWith({
    String? name,
    String? debitorNumber,
    bool? isActive,
    String? website,
    String? note,
    String? countryCode,
  }) => Manufacturer(
    id: id,
    name: name ?? this.name,
    debitorNumber: debitorNumber ?? this.debitorNumber,
    isActive: isActive ?? this.isActive,
    website: website ?? this.website,
    note: note ?? this.note,
    countryCode: countryCode ?? this.countryCode,
  );

  Json toJson() => {
    'id': id,
    'name': name,
    'debitorNumber': debitorNumber,
    'isActive': isActive,
    'website': website,
    'note': note,
    'countryCode': countryCode,
  };

  @override
  bool operator ==(Object other) => other is Manufacturer && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

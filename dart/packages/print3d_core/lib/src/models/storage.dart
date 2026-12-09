import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

import '../enums.dart';
import '../json.dart';

/// Reads the id under [idKey], or the id of the nested object under
/// [objectKey] as the C# library writes it; empty if neither is there.
String _refId(Json j, String idKey, String objectKey) {
  final id = j[idKey];
  if (id is String) return id;
  final nested = readObject(j, objectKey);
  return nested == null ? '' : readId(camelCaseKeys(nested), 'id');
}

/// A [Unit3d] by name, or by number as the C# library writes `Unit` (same
/// order).
Unit3d _readUnit(Json j, String key) {
  final value = j[key];
  if (value is int && value >= 0 && value < Unit3d.values.length) return Unit3d.values[value];
  return readEnum(j, key, Unit3d.values, Unit3d.gram);
}

DateTime? _readDate(Json j, String key) {
  final value = j[key];
  return value is String ? DateTime.tryParse(value) : null;
}

/// [amount] in [from] converted to [to]. Units of mass and of volume share
/// the base factor 1 (gram, milliliter), as in `UnitFactor` of the C# library.
double convertAmount(double amount, Unit3d from, Unit3d to) => from == to ? amount : amount * from.factor / to.factor;

/// A booking on a [Storage3dItem]: positive adds to the stock, negative
/// takes from it. Mirrors `Storage3dTransaction`; [amount] is in the unit of
/// the item, [unit] is the unit it was entered in.
@immutable
class Storage3dTransaction {
  const Storage3dTransaction({
    required this.id,
    required this.dateTime,
    required this.amount,
    this.itemId = '',
    this.unit = Unit3d.gram,
    this.calculationId = '',
    this.note = '',
  });

  /// Reads camelCase JSON and the PascalCase JSON of the C# library, where
  /// the item is a nested `Item` object.
  factory Storage3dTransaction.fromJson(Json json) {
    final j = camelCaseKeys(json);
    return Storage3dTransaction(
      id: readId(j, 'id'),
      itemId: _refId(j, 'itemId', 'item'),
      dateTime: _readDate(j, 'dateTime') ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      amount: readDouble(j, 'amount'),
      unit: _readUnit(j, 'unit'),
      calculationId: readString(j, 'calculationId'),
      note: readString(j, 'note'),
    );
  }

  final String id;
  final String itemId;
  final DateTime dateTime;

  /// In the unit of the item.
  final double amount;

  /// The unit the amount was entered in.
  final Unit3d unit;

  /// The calculation whose print used the material, empty otherwise. Not in
  /// the C# library.
  final String calculationId;

  /// Free text. Not in the C# library.
  final String note;

  bool get isAddition => amount > 0;

  Json toJson() => {
    'id': id,
    'itemId': itemId,
    'dateTime': dateTime.toUtc().toIso8601String(),
    'amount': amount,
    'unit': unit.name,
    'isAddition': isAddition,
    'calculationId': calculationId,
    'note': note,
  };

  @override
  bool operator ==(Object other) =>
      other is Storage3dTransaction &&
      other.id == id &&
      other.itemId == itemId &&
      other.dateTime == dateTime &&
      other.amount == amount &&
      other.unit == unit &&
      other.calculationId == calculationId &&
      other.note == note;

  @override
  int get hashCode => id.hashCode;
}

/// Books [amount] given in [unit] on an item kept in [itemUnit], converted
/// like `AddToStock` / `UpdateStockAmount` of the C# library.
Storage3dTransaction stockTransaction({
  required String itemId,
  required double amount,
  required Unit3d unit,
  required Unit3d itemUnit,
  DateTime? dateTime,
  String? id,
  String calculationId = '',
  String note = '',
}) => Storage3dTransaction(
  id: id ?? newId(),
  itemId: itemId,
  dateTime: dateTime ?? DateTime.now().toUtc(),
  amount: convertAmount(amount, unit, itemUnit),
  unit: unit,
  calculationId: calculationId,
  note: note,
);

/// The stock left: the sum of the [transactions], in the item's unit.
/// Mirrors `Storage3dItem.GetAvailableAmount`.
double stockAmount(Iterable<Storage3dTransaction> transactions) => transactions.fold(0, (sum, t) => sum + t.amount);

/// A spool, bottle or package of a material in stock. Mirrors
/// `Storage3dItem`; the material and the location are referenced by id.
@immutable
class Storage3dItem {
  const Storage3dItem({
    required this.id,
    this.name = '',
    this.materialId = '',
    this.locationId = '',
    this.unit = Unit3d.gram,
    this.lot = '',
    this.color = '',
    this.openedAt,
    this.transactions = const [],
  });

  /// Reads camelCase JSON and the PascalCase JSON of the C# library, where
  /// the material is a nested `Material` object.
  factory Storage3dItem.fromJson(Json json) {
    final j = camelCaseKeys(json);
    return Storage3dItem(
      id: readId(j, 'id'),
      name: readString(j, 'name'),
      materialId: _refId(j, 'materialId', 'material'),
      locationId: readString(j, 'locationId'),
      unit: _readUnit(j, 'unit'),
      lot: readString(j, 'lot'),
      color: readString(j, 'color'),
      openedAt: _readDate(j, 'openedAt'),
      transactions: readList(j, 'transactions', Storage3dTransaction.fromJson),
    );
  }

  final String id;
  final String name;
  final String materialId;

  /// The [Storage3dLocation], empty if not stored anywhere in particular.
  /// Not in the C# library (there the location lists its items).
  final String locationId;

  /// The unit of the stock amount. Not in the C# library (it uses the
  /// material's unit).
  final Unit3d unit;

  /// Lot or batch number. Not in the C# library.
  final String lot;

  /// Color name or hex code. Not in the C# library.
  final String color;

  /// When the spool was opened. Not in the C# library.
  final DateTime? openedAt;
  final List<Storage3dTransaction> transactions;

  /// The stock left, see [stockAmount].
  double get amount => stockAmount(transactions);

  Storage3dItem copyWith({
    String? name,
    String? materialId,
    String? locationId,
    Unit3d? unit,
    String? lot,
    String? color,
    DateTime? Function()? openedAt,
    List<Storage3dTransaction>? transactions,
  }) => Storage3dItem(
    id: id,
    name: name ?? this.name,
    materialId: materialId ?? this.materialId,
    locationId: locationId ?? this.locationId,
    unit: unit ?? this.unit,
    lot: lot ?? this.lot,
    color: color ?? this.color,
    openedAt: openedAt != null ? openedAt() : this.openedAt,
    transactions: transactions ?? this.transactions,
  );

  Json toJson() => {
    'id': id,
    'name': name,
    'materialId': materialId,
    'locationId': locationId,
    'unit': unit.name,
    'lot': lot,
    'color': color,
    'openedAt': openedAt?.toUtc().toIso8601String(),
    'transactions': [for (final t in transactions) t.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      other is Storage3dItem &&
      other.id == id &&
      other.name == name &&
      other.materialId == materialId &&
      other.locationId == locationId &&
      other.unit == unit &&
      other.lot == lot &&
      other.color == color &&
      other.openedAt == openedAt &&
      const ListEquality<Storage3dTransaction>().equals(other.transactions, transactions);

  @override
  int get hashCode => id.hashCode;
}

/// A shelf, box or drawer. Mirrors `Storage3dLocation`; its items reference
/// it by [Storage3dItem.locationId].
@immutable
class Storage3dLocation {
  const Storage3dLocation({required this.id, this.location = '', this.capacity = 32});

  factory Storage3dLocation.fromJson(Json json) {
    final j = camelCaseKeys(json);
    return Storage3dLocation(
      id: readId(j, 'id'),
      location: readString(j, 'location'),
      capacity: readInt(j, 'capacity', 32),
    );
  }

  final String id;
  final String location;

  /// How many items fit.
  final int capacity;

  Storage3dLocation copyWith({String? location, int? capacity}) =>
      Storage3dLocation(id: id, location: location ?? this.location, capacity: capacity ?? this.capacity);

  Json toJson() => {'id': id, 'location': location, 'capacity': capacity};

  @override
  bool operator ==(Object other) =>
      other is Storage3dLocation && other.id == id && other.location == location && other.capacity == capacity;

  @override
  int get hashCode => id.hashCode;
}

/// A store with several locations. Mirrors `Storage3d`.
@immutable
class Storage3d {
  const Storage3d({required this.id, this.name = '', this.capacity = 32, this.locations = const []});

  factory Storage3d.fromJson(Json json) {
    final j = camelCaseKeys(json);
    return Storage3d(
      id: readId(j, 'id'),
      name: readString(j, 'name'),
      capacity: readInt(j, 'capacity', 32),
      locations: readList(j, 'locations', Storage3dLocation.fromJson),
    );
  }

  final String id;
  final String name;
  final int capacity;
  final List<Storage3dLocation> locations;

  Json toJson() => {
    'id': id,
    'name': name,
    'capacity': capacity,
    'locations': [for (final l in locations) l.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      other is Storage3d &&
      other.id == id &&
      other.name == name &&
      other.capacity == capacity &&
      const ListEquality<Storage3dLocation>().equals(other.locations, locations);

  @override
  int get hashCode => id.hashCode;
}

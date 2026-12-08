import 'package:uuid/uuid.dart';

import 'enums.dart';

const _uuid = Uuid();

/// The empty GUID used by the C# library (`Guid.Empty`).
const String emptyId = '00000000-0000-0000-0000-000000000000';

/// Creates a new random id (UUID v4), like `Guid.NewGuid()`.
String newId() => _uuid.v4();

/// Internal JSON helpers. All models use camelCase keys and enum names.
typedef Json = Map<String, Object?>;

/// [json] with camelCase keys: the C# library writes PascalCase keys
/// (`System.Text.Json` without naming policy), e.g. `CustomerId` or `VAT`.
/// Keys that exist in camelCase already win.
Json camelCaseKeys(Json json) {
  String camel(String key) {
    if (key.isEmpty) return key;
    if (key.toUpperCase() == key) return key.toLowerCase();
    return key[0].toLowerCase() + key.substring(1);
  }

  return {
    for (final e in json.entries) camel(e.key): e.value,
    for (final e in json.entries)
      if (camel(e.key) == e.key) e.key: e.value,
  };
}

double readDouble(Json json, String key, [double fallback = 0]) {
  final v = json[key];
  if (v == null) return fallback;
  if (v is num) return v.toDouble();
  throw FormatException('"$key" must be a number, got ${v.runtimeType}');
}

int readInt(Json json, String key, [int fallback = 0]) {
  final v = json[key];
  if (v == null) return fallback;
  if (v is num) return v.toInt();
  throw FormatException('"$key" must be a number, got ${v.runtimeType}');
}

bool readBool(Json json, String key, [bool fallback = false]) {
  final v = json[key];
  if (v == null) return fallback;
  if (v is bool) return v;
  throw FormatException('"$key" must be a bool, got ${v.runtimeType}');
}

String readString(Json json, String key, [String fallback = '']) {
  final v = json[key];
  if (v == null) return fallback;
  if (v is String) return v;
  throw FormatException('"$key" must be a string, got ${v.runtimeType}');
}

String readId(Json json, String key) {
  final v = json[key];
  if (v is String && v.isNotEmpty) return v;
  return newId();
}

T readEnum<T extends Enum>(Json json, String key, List<T> values, T fallback) {
  final v = json[key];
  if (v == null) return fallback;
  return enumByName(values, v);
}

Json? readObject(Json json, String key) {
  final v = json[key];
  if (v == null) return null;
  if (v is Map<String, Object?>) return v;
  throw FormatException('"$key" must be an object, got ${v.runtimeType}');
}

List<T> readList<T>(Json json, String key, T Function(Json) fromJson) {
  final v = json[key];
  if (v == null) return const [];
  if (v is! List<Object?>) {
    throw FormatException('"$key" must be a list, got ${v.runtimeType}');
  }
  return List<T>.unmodifiable(
    v.map((e) {
      if (e is Map<String, Object?>) return fromJson(e);
      throw FormatException('"$key" must contain objects');
    }),
  );
}

/// Rounds like C# `Math.Round(value, digits)` (midpoint to even).
double roundHalfEven(double value, int digits) {
  var factor = 1.0;
  for (var i = 0; i < digits; i++) {
    factor *= 10;
  }
  final scaled = value * factor;
  final floor = scaled.floorToDouble();
  final diff = scaled - floor;
  double rounded;
  if (diff > 0.5) {
    rounded = floor + 1;
  } else if (diff < 0.5) {
    rounded = floor;
  } else {
    rounded = floor % 2 == 0 ? floor : floor + 1;
  }
  return rounded / factor;
}

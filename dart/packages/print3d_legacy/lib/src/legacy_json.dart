import 'package:print3d_core/print3d_core.dart';
import 'package:uuid/uuid.dart';

/// JSON as Newtonsoft wrote it in the Xamarin app: PascalCase keys, enums as
/// numbers, `00000000-...` for ids that are not set, `null` for empty values.
typedef LegacyJson = Map<String, Object?>;

/// Reads a value of a legacy object leniently: wrong types and `null` give
/// the fallback, so one odd value does not stop an import.
extension LegacyRead on LegacyJson {
  String str(String key, [String fallback = '']) => switch (this[key]) {
    final String s => s,
    final num n => n.toString(),
    _ => fallback,
  };

  double dbl(String key, [double fallback = 0]) => switch (this[key]) {
    final num n when n.isFinite => n.toDouble(),
    final String s => double.tryParse(s) ?? fallback,
    _ => fallback,
  };

  int integer(String key, [int fallback = 0]) => switch (this[key]) {
    final num n => n.toInt(),
    final String s => int.tryParse(s) ?? fallback,
    _ => fallback,
  };

  bool flag(String key, [bool fallback = false]) => switch (this[key]) {
    final bool b => b,
    _ => fallback,
  };

  /// The id at [key], or `null` when it is missing or the empty GUID.
  String? id(String key) => switch (this[key]) {
    final String s when s.isNotEmpty && s != emptyId => s,
    _ => null,
  };

  LegacyJson? object(String key) => switch (this[key]) {
    final Map<String, Object?> m => m,
    _ => null,
  };

  List<LegacyJson> objects(String key) => switch (this[key]) {
    final List<Object?> list => [
      for (final e in list)
        if (e is Map<String, Object?>) e,
    ],
    _ => const [],
  };

  /// An enum stored by C# as number (its index; the order of the Dart enums
  /// matches C#) or as name.
  T enumOf<T extends Enum>(String key, List<T> values, T fallback) => switch (this[key]) {
    final int i when i >= 0 && i < values.length => values[i],
    final String s => values.where((v) => v.name.toLowerCase() == s.toLowerCase()).firstOrNull ?? fallback,
    _ => fallback,
  };
}

const _uuid = Uuid();

/// Namespace of the ids that the import derives for objects without an id
/// of their own, so that importing the same data twice gives the same ids.
const _namespace = '6d3f6c2e-8f9e-4f6a-9c43-0b8d3a3c1e26';

/// A stable id for [parts], e.g. the print info of a file.
String derivedId(List<String> parts) => _uuid.v5(_namespace, parts.join('/'));

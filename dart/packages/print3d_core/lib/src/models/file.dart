import 'package:meta/meta.dart';

import '../enums.dart';
import '../json.dart';

/// Weight of a print file. Mirrors `File3dWeight`.
@immutable
class File3dWeight {
  const File3dWeight({this.weight = 0, this.unit = Unit3d.gram});

  factory File3dWeight.fromJson(Json json) =>
      File3dWeight(weight: readDouble(json, 'weight'), unit: readEnum(json, 'unit', Unit3d.values, Unit3d.gram));

  /// The C# default for a new file: weight -1 g (= unknown).
  static const unknown = File3dWeight(weight: -1);

  final double weight;
  final Unit3d unit;

  double get weightInGram => weight * unit.factor;

  Json toJson() => {'weight': weight, 'unit': unit.name};
}

/// A print file (G-code, STL, ...). Mirrors `File3d`.
@immutable
class File3d {
  const File3d({
    required this.id,
    this.name = '',
    this.fileName = '',
    this.filePath = '',
    this.volume = 0,
    this.weight = File3dWeight.unknown,
    this.printTime = 0,
  });

  factory File3d.fromJson(Json json) {
    final weight = readObject(json, 'weight');
    return File3d(
      id: readId(json, 'id'),
      name: readString(json, 'name'),
      fileName: readString(json, 'fileName'),
      filePath: readString(json, 'filePath'),
      volume: readDouble(json, 'volume'),
      // Like C#, a file without weight defaults to -1 g (unknown).
      weight: weight == null ? File3dWeight.unknown : File3dWeight.fromJson(weight),
      printTime: readDouble(json, 'printTime'),
    );
  }

  final String id;
  final String name;
  final String fileName;
  final String filePath;

  /// Volume in cm³. If > 0 it takes precedence over [weight].
  final double volume;
  final File3dWeight? weight;

  /// Print time in hours.
  final double printTime;

  File3d copyWith({
    String? name,
    String? fileName,
    String? filePath,
    double? volume,
    File3dWeight? Function()? weight,
    double? printTime,
  }) => File3d(
    id: id,
    name: name ?? this.name,
    fileName: fileName ?? this.fileName,
    filePath: filePath ?? this.filePath,
    volume: volume ?? this.volume,
    weight: weight != null ? weight() : this.weight,
    printTime: printTime ?? this.printTime,
  );

  Json toJson() => {
    'id': id,
    'name': name,
    'fileName': fileName,
    'filePath': filePath,
    'volume': volume,
    if (weight != null) 'weight': weight!.toJson(),
    'printTime': printTime,
  };

  @override
  bool operator ==(Object other) => other is File3d && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Usage of a file in a calculation. Mirrors `File3dUsage`.
@immutable
class File3dUsage {
  const File3dUsage({
    required this.id,
    this.file,
    this.quantity = 1,
    this.multiplyPrintTimeWithQuantity = true,
    this.printTimeQuantityFactor = 1,
  });

  factory File3dUsage.fromJson(Json json) {
    final file = readObject(json, 'file');
    return File3dUsage(
      id: readId(json, 'id'),
      file: file == null ? null : File3d.fromJson(file),
      quantity: readInt(json, 'quantity', 1),
      multiplyPrintTimeWithQuantity: readBool(json, 'multiplyPrintTimeWithQuantity', true),
      printTimeQuantityFactor: readDouble(json, 'printTimeQuantityFactor', 1),
    );
  }

  final String id;
  final File3d? file;
  final int quantity;
  final bool multiplyPrintTimeWithQuantity;
  final double printTimeQuantityFactor;

  File3dUsage copyWith({
    File3d? Function()? file,
    int? quantity,
    bool? multiplyPrintTimeWithQuantity,
    double? printTimeQuantityFactor,
  }) => File3dUsage(
    id: id,
    file: file != null ? file() : this.file,
    quantity: quantity ?? this.quantity,
    multiplyPrintTimeWithQuantity: multiplyPrintTimeWithQuantity ?? this.multiplyPrintTimeWithQuantity,
    printTimeQuantityFactor: printTimeQuantityFactor ?? this.printTimeQuantityFactor,
  );

  Json toJson() => {
    'id': id,
    if (file != null) 'file': file!.toJson(),
    'quantity': quantity,
    'multiplyPrintTimeWithQuantity': multiplyPrintTimeWithQuantity,
    'printTimeQuantityFactor': printTimeQuantityFactor,
  };
}

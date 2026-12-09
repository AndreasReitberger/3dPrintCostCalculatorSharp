import 'dart:math' as math;
import 'dart:typed_data';

import 'package:meta/meta.dart';

/// The container format of a sliced file.
enum SlicedFileFormat {
  /// Plain text G-code (`.gcode`, `.gco`, `.g`).
  gcode,

  /// Prusa binary G-code (`.bgcode`).
  bgcode,

  /// 3MF project or sliced 3MF (`.3mf`, `.gcode.3mf`).
  threeMf,
}

/// Usage of one filament (extruder or AMS slot) in a sliced file.
@immutable
class SlicedFilament {
  const SlicedFilament({
    required this.index,
    this.type,
    this.color,
    this.name,
    this.lengthMm,
    this.weightG,
    this.volumeCm3,
    this.density,
    this.diameterMm,
  });

  /// Zero based extruder or slot index.
  final int index;

  /// Material type as the slicer names it, for example `PLA` or `PETG`.
  final String? type;

  /// Colour as `#RRGGBB`.
  final String? color;

  /// Name of the filament profile in the slicer, for example `Prusament PLA`.
  final String? name;

  final double? lengthMm;
  final double? weightG;
  final double? volumeCm3;

  /// Density in g/cm³ from the slicer profile, if the file has it.
  final double? density;

  /// Filament diameter in mm from the slicer profile, if the file has it.
  final double? diameterMm;

  /// Volume from [volumeCm3], or from [lengthMm] and the filament diameter
  /// ([diameterMm], else [defaultDiameterMm]).
  double? volumeFor({double defaultDiameterMm = 1.75}) {
    if (volumeCm3 != null) return volumeCm3;
    final length = lengthMm;
    if (length == null) return null;
    final radius = (diameterMm ?? defaultDiameterMm) / 2;
    return math.pi * radius * radius * length / 1000;
  }

  /// Weight from [weightG], or from the volume and [density] (else
  /// [defaultDensity], for example the density of the chosen material).
  double? weightFor({double? defaultDensity, double defaultDiameterMm = 1.75}) {
    if (weightG != null) return weightG;
    final d = density ?? defaultDensity;
    final volume = volumeFor(defaultDiameterMm: defaultDiameterMm);
    if (d == null || volume == null) return null;
    return volume * d;
  }

  SlicedFilament copyWith({
    String? type,
    String? color,
    String? name,
    double? lengthMm,
    double? weightG,
    double? volumeCm3,
    double? density,
    double? diameterMm,
  }) => SlicedFilament(
    index: index,
    type: type ?? this.type,
    color: color ?? this.color,
    name: name ?? this.name,
    lengthMm: lengthMm ?? this.lengthMm,
    weightG: weightG ?? this.weightG,
    volumeCm3: volumeCm3 ?? this.volumeCm3,
    density: density ?? this.density,
    diameterMm: diameterMm ?? this.diameterMm,
  );

  Map<String, Object?> toJson() => {
    'index': index,
    if (type != null) 'type': type,
    if (color != null) 'color': color,
    if (name != null) 'name': name,
    if (lengthMm != null) 'lengthMm': lengthMm,
    if (weightG != null) 'weightG': weightG,
    if (volumeCm3 != null) 'volumeCm3': volumeCm3,
    if (density != null) 'density': density,
    if (diameterMm != null) 'diameterMm': diameterMm,
  };

  @override
  String toString() => 'SlicedFilament(${toJson()})';
}

/// What a sliced file tells about its print.
@immutable
class SlicedFileInfo {
  const SlicedFileInfo({
    required this.format,
    this.slicer,
    this.slicerVersion,
    this.printTime,
    this.printTimeSimulated = false,
    this.filaments = const [],
    this.layerHeight,
    this.nozzleDiameter,
    this.printerModel,
    this.plates,
    this.thumbnailPng,
  });

  final SlicedFileFormat format;

  /// Slicer name, for example `PrusaSlicer`, `OrcaSlicer`, `Cura`.
  final String? slicer;
  final String? slicerVersion;

  /// Estimated print time of all plates.
  final Duration? printTime;

  /// Whether [printTime] comes from simulating the moves, because the file
  /// had no estimate of the slicer.
  final bool printTimeSimulated;

  /// Used filaments; filaments the print does not use are left out.
  final List<SlicedFilament> filaments;

  /// Layer height in mm.
  final double? layerHeight;

  /// Nozzle diameter in mm (first extruder).
  final double? nozzleDiameter;

  final String? printerModel;

  /// Number of sliced plates of a 3MF file.
  final int? plates;

  /// The largest PNG thumbnail of the file.
  final Uint8List? thumbnailPng;

  /// Print time in hours, as `File3d.printTime` expects it.
  double? get printTimeHours => printTime == null ? null : printTime!.inMilliseconds / Duration.millisecondsPerHour;

  /// Sum of the known filament weights, or `null` if no weight is known.
  double? get totalWeightG => _sum(filaments.map((f) => f.weightG));

  /// Sum of the known filament lengths, or `null` if no length is known.
  double? get totalLengthMm => _sum(filaments.map((f) => f.lengthMm));

  /// Whether the file had anything useful for a calculation.
  bool get hasUsage => printTime != null || filaments.isNotEmpty;

  static double? _sum(Iterable<double?> values) {
    final known = values.whereType<double>().toList();
    return known.isEmpty ? null : known.fold<double>(0, (a, b) => a + b);
  }

  SlicedFileInfo copyWith({
    String? slicer,
    String? slicerVersion,
    Duration? printTime,
    bool? printTimeSimulated,
    List<SlicedFilament>? filaments,
    double? layerHeight,
    double? nozzleDiameter,
    String? printerModel,
    int? plates,
    Uint8List? thumbnailPng,
  }) => SlicedFileInfo(
    format: format,
    slicer: slicer ?? this.slicer,
    slicerVersion: slicerVersion ?? this.slicerVersion,
    printTime: printTime ?? this.printTime,
    printTimeSimulated: printTimeSimulated ?? this.printTimeSimulated,
    filaments: filaments ?? this.filaments,
    layerHeight: layerHeight ?? this.layerHeight,
    nozzleDiameter: nozzleDiameter ?? this.nozzleDiameter,
    printerModel: printerModel ?? this.printerModel,
    plates: plates ?? this.plates,
    thumbnailPng: thumbnailPng ?? this.thumbnailPng,
  );

  /// JSON for tests and logs; the thumbnail is given by its size only.
  Map<String, Object?> toJson() => {
    'format': format.name,
    if (slicer != null) 'slicer': slicer,
    if (slicerVersion != null) 'slicerVersion': slicerVersion,
    if (printTime != null) 'printTimeSeconds': printTime!.inSeconds,
    if (printTimeSimulated) 'printTimeSimulated': true,
    'filaments': [for (final f in filaments) f.toJson()],
    if (layerHeight != null) 'layerHeight': layerHeight,
    if (nozzleDiameter != null) 'nozzleDiameter': nozzleDiameter,
    if (printerModel != null) 'printerModel': printerModel,
    if (plates != null) 'plates': plates,
    if (thumbnailPng != null) 'thumbnailBytes': thumbnailPng!.length,
  };

  @override
  String toString() => 'SlicedFileInfo(${toJson()})';
}

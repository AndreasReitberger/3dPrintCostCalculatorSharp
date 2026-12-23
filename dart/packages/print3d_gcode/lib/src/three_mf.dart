import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'gcode_header.dart';
import 'sliced_file_info.dart';
import 'unpack.dart';

/// Whether [bytes] start like a ZIP archive (3MF files are ZIP archives).
bool isZip(Uint8List bytes) =>
    bytes.length >= 4 && bytes[0] == 0x50 && bytes[1] == 0x4B && bytes[2] == 0x03 && bytes[3] == 0x04;

final _attribute = RegExp(r'([\w:-]+)\s*=\s*"([^"]*)"');
final _metadata = RegExp(r'<metadata\s+([^>]*?)/?>', caseSensitive: false);
final _plate = RegExp(r'<plate>([\s\S]*?)</plate>', caseSensitive: false);
final _filament = RegExp(r'<filament\s+([^>]*?)/?>', caseSensitive: false);
final _headerItem = RegExp(r'<header_item\s+([^>]*?)/?>', caseSensitive: false);
final _application = RegExp(r'<metadata\s+name="Application"\s*>([^<]*)</metadata>', caseSensitive: false);

Map<String, String> _attributes(String text) => {for (final m in _attribute.allMatches(text)) m.group(1)!: m.group(2)!};

/// Reads a 3MF file of PrusaSlicer, OrcaSlicer, Bambu Studio or Creality
/// Print, sliced (`.gcode.3mf`) or not:
///
/// * `Metadata/slice_info.config`: print time, weight and filaments per plate
///   (Bambu Studio, OrcaSlicer),
/// * `Metadata/plate_*.gcode`: the G-code of sliced plates (only its start and
///   end are read),
/// * `Metadata/project_settings.config` (JSON) and `Metadata/Slic3r_PE.config`
///   (PrusaSlicer): layer height, nozzle, printer and filament types,
/// * `3D/3dmodel.model`: the application that wrote the file,
/// * PNG thumbnails: `Metadata/plate_1.png`, else `Metadata/thumbnail.png`.
///
/// A project that was never sliced has no print time and no filament usage.
///
/// Throws a [FormatException] if a file of the archive is larger than
/// [maxUnpackedBytes].
SlicedFileInfo parseThreeMf(Uint8List bytes, {int maxUnpackedBytes = defaultMaxUnpackedBytes}) {
  final archive = LimitedZip(bytes, maxUnpackedBytes: maxUnpackedBytes);
  ArchiveFile? find(String name) {
    for (final file in archive.files) {
      if (file.name.toLowerCase() == name.toLowerCase()) return file;
    }
    return null;
  }

  String? text(String name) {
    final file = find(name);
    return file == null ? null : utf8.decode(archive.read(file), allowMalformed: true);
  }

  var info = const SlicedFileInfo(format: SlicedFileFormat.threeMf);

  // Slicer from the model's metadata: "BambuStudio-01.09.00.70".
  final model = text('3D/3dmodel.model');
  final app = model == null ? null : _application.firstMatch(model)?.group(1)?.trim();
  if (app != null && app.isNotEmpty) {
    final dash = app.lastIndexOf('-');
    info = dash > 0
        ? info.copyWith(slicer: slicerDisplayName(app.substring(0, dash)), slicerVersion: app.substring(dash + 1))
        : info.copyWith(slicer: slicerDisplayName(app));
  }

  // Sliced plates: G-code of each plate.
  final plateFiles =
      archive.files.where((f) => RegExp(r'^metadata/plate_\d+\.gcode$').hasMatch(f.name.toLowerCase())).toList()
        ..sort((a, b) => a.name.compareTo(b.name));
  final plates = [for (final f in plateFiles) parseGcodeBytes(archive.read(f))];
  if (plates.isNotEmpty) {
    info = _mergeMissing(info, plates.first).copyWith(
      plates: plates.length,
      printTime: _sumDurations(plates.map((p) => p.printTime)),
      filaments: _sumFilaments(plates.expand((p) => p.filaments)),
    );
  }

  // Bambu Studio and OrcaSlicer: slice info of all plates.
  final sliceInfo = text('Metadata/slice_info.config');
  if (sliceInfo != null) info = _applySliceInfo(info, sliceInfo);

  // Settings of the project.
  final projectSettings = text('Metadata/project_settings.config');
  if (projectSettings != null) info = _applyProjectSettings(info, projectSettings);
  final prusaConfig = text('Metadata/Slic3r_PE.config');
  if (prusaConfig != null) info = _mergeMissing(info, parseGcodeComments(commentsOf(prusaConfig)));

  // Bambu Studio names the printer by an id ("C11") only in the slice info.
  if (info.printerModel == null && sliceInfo != null) {
    final id = RegExp(r'key="printer_model_id"\s+value="([^"]+)"').firstMatch(sliceInfo)?.group(1);
    if (id != null && id.isNotEmpty) info = info.copyWith(printerModel: id);
  }

  final thumbnail = find('Metadata/plate_1.png') ?? find('Metadata/thumbnail.png');
  if (thumbnail != null) info = info.copyWith(thumbnailPng: archive.read(thumbnail));

  return SlicedFileInfo(
    format: SlicedFileFormat.threeMf,
    slicer: info.slicer,
    slicerVersion: info.slicerVersion,
    printTime: info.printTime,
    filaments: info.filaments,
    layerHeight: info.layerHeight,
    nozzleDiameter: info.nozzleDiameter,
    printerModel: info.printerModel,
    plates: info.plates,
    thumbnailPng: info.thumbnailPng,
  );
}

/// [info] with the values it misses taken from [other]. Filaments get their
/// missing type, colour and name from [other]'s filament of the same index.
SlicedFileInfo _mergeMissing(SlicedFileInfo info, SlicedFileInfo other) {
  final byIndex = {for (final f in other.filaments) f.index: f};
  return SlicedFileInfo(
    format: info.format,
    slicer: info.slicer ?? other.slicer,
    slicerVersion: info.slicer != null ? info.slicerVersion : other.slicerVersion,
    printTime: info.printTime ?? other.printTime,
    filaments: [
      for (final f in info.filaments)
        f.copyWith(
          type: f.type ?? byIndex[f.index]?.type,
          color: f.color ?? byIndex[f.index]?.color,
          name: f.name ?? byIndex[f.index]?.name,
          density: f.density ?? byIndex[f.index]?.density,
          diameterMm: f.diameterMm ?? byIndex[f.index]?.diameterMm,
        ),
    ],
    layerHeight: info.layerHeight ?? other.layerHeight,
    nozzleDiameter: info.nozzleDiameter ?? other.nozzleDiameter,
    printerModel: info.printerModel ?? other.printerModel,
    plates: info.plates ?? other.plates,
    thumbnailPng: info.thumbnailPng ?? other.thumbnailPng,
  );
}

Duration? _sumDurations(Iterable<Duration?> values) {
  final known = values.whereType<Duration>().toList();
  return known.isEmpty ? null : known.reduce((a, b) => a + b);
}

double? _add(double? a, double? b) => a == null ? b : (b == null ? a : a + b);

List<SlicedFilament> _sumFilaments(Iterable<SlicedFilament> filaments) {
  final byIndex = <int, SlicedFilament>{};
  for (final f in filaments) {
    final known = byIndex[f.index];
    byIndex[f.index] = known == null
        ? f
        : known.copyWith(
            lengthMm: _add(known.lengthMm, f.lengthMm),
            weightG: _add(known.weightG, f.weightG),
            volumeCm3: _add(known.volumeCm3, f.volumeCm3),
          );
  }
  return [for (final key in byIndex.keys.toList()..sort()) byIndex[key]!];
}

SlicedFileInfo _applySliceInfo(SlicedFileInfo info, String xml) {
  final header = {
    for (final m in _headerItem.allMatches(xml))
      if (_attributes(m.group(1)!) case {'key': final k, 'value': final v}) k: v,
  };
  var prediction = 0.0;
  var hasPrediction = false;
  final filaments = <SlicedFilament>[];
  double? nozzle;
  var plates = 0;
  for (final plate in _plate.allMatches(xml)) {
    plates++;
    final body = plate.group(1)!;
    final meta = {
      for (final m in _metadata.allMatches(body))
        if (_attributes(m.group(1)!) case {'key': final k, 'value': final v}) k: v,
    };
    final seconds = double.tryParse(meta['prediction'] ?? '');
    if (seconds != null) {
      prediction += seconds;
      hasPrediction = true;
    }
    nozzle ??= double.tryParse((meta['nozzle_diameters'] ?? '').split(',').first);
    for (final m in _filament.allMatches(body)) {
      final a = _attributes(m.group(1)!);
      final id = int.tryParse(a['id'] ?? '');
      if (id == null) continue;
      final usedM = double.tryParse(a['used_m'] ?? '');
      filaments.add(
        SlicedFilament(
          index: id - 1,
          type: a['type'],
          color: a['color'],
          lengthMm: usedM == null ? null : usedM * 1000,
          weightG: double.tryParse(a['used_g'] ?? ''),
        ),
      );
    }
  }
  if (plates == 0) return info;
  final summed = usedFilaments(_sumFilaments(filaments));
  final version = header['X-BBL-Client-Version'];
  return SlicedFileInfo(
    format: info.format,
    slicer: info.slicer,
    slicerVersion: info.slicerVersion ?? version,
    printTime: hasPrediction ? Duration(milliseconds: (prediction * 1000).round()) : info.printTime,
    // Slice info has the weights the printer reports; keep names, densities
    // and lengths of the plate G-code where it lacks them.
    filaments: summed.isEmpty
        ? info.filaments
        : _mergeMissing(SlicedFileInfo(format: info.format, filaments: summed), info).filaments,
    layerHeight: info.layerHeight,
    nozzleDiameter: info.nozzleDiameter ?? nozzle,
    printerModel: info.printerModel,
    plates: plates,
    thumbnailPng: info.thumbnailPng,
  );
}

SlicedFileInfo _applyProjectSettings(SlicedFileInfo info, String json) {
  Object? decoded;
  try {
    decoded = jsonDecode(json);
  } on FormatException {
    return info;
  }
  if (decoded is! Map<String, Object?>) return info;
  final settings = decoded;
  String? at(String key, int i) => switch (settings[key]) {
    final List<Object?> list when i < list.length => list[i]?.toString(),
    final String value => value,
    _ => null,
  };
  return SlicedFileInfo(
    format: info.format,
    slicer: info.slicer,
    slicerVersion: info.slicerVersion,
    printTime: info.printTime,
    filaments: [
      for (final f in info.filaments)
        f.copyWith(
          type: f.type ?? at('filament_type', f.index),
          color: f.color ?? at('filament_colour', f.index),
          name: f.name ?? at('filament_settings_id', f.index),
          density: f.density ?? double.tryParse(at('filament_density', f.index) ?? ''),
          diameterMm: f.diameterMm ?? double.tryParse(at('filament_diameter', f.index) ?? ''),
        ),
    ],
    layerHeight: info.layerHeight ?? double.tryParse(at('layer_height', 0) ?? ''),
    nozzleDiameter: info.nozzleDiameter ?? double.tryParse(at('nozzle_diameter', 0) ?? ''),
    printerModel: info.printerModel ?? at('printer_model', 0),
    plates: info.plates,
    thumbnailPng: info.thumbnailPng,
  );
}

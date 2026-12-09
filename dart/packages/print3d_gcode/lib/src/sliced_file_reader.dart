import 'dart:convert';
import 'dart:typed_data';

import 'bgcode.dart';
import 'gcode_header.dart';
import 'simulator.dart';
import 'sliced_file_info.dart';
import 'three_mf.dart';

/// File name endings [readSlicedFile] reads.
const slicedFileExtensions = ['gcode', 'gco', 'g', 'bgcode', '3mf'];

/// Reads a sliced file; the format is found from its content, so the file
/// name does not matter.
///
/// With [simulate], a text G-code file without a print time estimate of the
/// slicer gets one from [simulateGcode]; this reads the whole file and can
/// take a while, so run it in an isolate.
///
/// Throws a [FormatException] for files that are none of the known formats.
SlicedFileInfo readSlicedFile(Uint8List bytes, {bool simulate = false}) {
  if (isBgcode(bytes)) return parseBgcode(bytes);
  if (isZip(bytes)) return parseThreeMf(bytes);
  if (!_looksLikeText(bytes)) throw const FormatException('Not a G-code, binary G-code or 3MF file');

  var info = parseGcodeBytes(bytes);
  if (simulate && info.printTime == null) {
    final simulation = simulateGcode(utf8.decode(bytes, allowMalformed: true));
    info = info.copyWith(
      printTime: simulation.printTime,
      printTimeSimulated: true,
      filaments: info.filaments.isNotEmpty
          ? null
          : usedFilaments([
              for (final (i, length) in simulation.filamentLengthsMm.indexed)
                SlicedFilament(index: i, lengthMm: length),
            ]),
    );
  }
  return info;
}

/// Text files have no zero bytes in their first kilobytes.
bool _looksLikeText(Uint8List bytes) {
  final end = bytes.length < 4096 ? bytes.length : 4096;
  for (var i = 0; i < end; i++) {
    if (bytes[i] == 0) return false;
  }
  return true;
}

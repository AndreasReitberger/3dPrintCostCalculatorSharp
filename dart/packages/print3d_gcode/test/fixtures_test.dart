import 'dart:convert';
import 'dart:io';

import 'package:print3d_gcode/print3d_gcode.dart';
import 'package:test/test.dart';

/// Every file in `test/fixtures` is read and compared with the JSON next to
/// it (`<file>.json`, written by `dart run tool/update_expected.dart`).
///
/// The `.bgcode` and `.3mf` of the calibration cube are real files of
/// PrusaSlicer 2.9.4; the text G-code fixtures keep only the comments the
/// slicers write, without the moves.
void main() {
  final fixtures =
      Directory(
          'test/fixtures',
        ).listSync().whereType<File>().where((f) => !f.path.endsWith('.json') && !f.path.endsWith('.stl')).toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  for (final file in fixtures) {
    final name = file.uri.pathSegments.last;
    test(name, () {
      final expected = jsonDecode(File('${file.path}.json').readAsStringSync());
      final info = readSlicedFile(file.readAsBytesSync());
      expect(jsonDecode(jsonEncode(info.toJson())), expected);
    });
  }

  test('thumbnails are PNG files', () {
    for (final name in [
      'prusaslicer_xl_xyz_cube.bgcode',
      'prusaslicer_project_xyz_cube.3mf',
      'prusaslicer_mk4.gcode',
    ]) {
      final png = readSlicedFile(File('test/fixtures/$name').readAsBytesSync()).thumbnailPng!;
      expect(png.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47], reason: name);
    }
  });

  test('the real binary G-code of PrusaSlicer', () {
    final info = readSlicedFile(File('test/fixtures/prusaslicer_xl_xyz_cube.bgcode').readAsBytesSync());
    expect(info.format, SlicedFileFormat.bgcode);
    expect(info.printTime, const Duration(minutes: 22, seconds: 6));
    expect(info.printTimeHours, closeTo(0.3683, 0.0001));
    // The second extruder (PETG) is not used and left out.
    expect(info.filaments, hasLength(1));
    expect(info.totalWeightG, 4.53);
    // The largest of the PNG thumbnails (QOI thumbnails are skipped).
    expect(info.thumbnailPng, hasLength(25173));
  });
}

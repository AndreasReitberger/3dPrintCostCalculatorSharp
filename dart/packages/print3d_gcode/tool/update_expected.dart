import 'dart:convert';
import 'dart:io';

import 'package:print3d_gcode/print3d_gcode.dart';

/// Writes `test/fixtures/<file>.json` with what print3d_gcode reads from each
/// fixture. Review the diff before committing: the files are the expected
/// values of `test/fixtures_test.dart`.
void main() {
  final fixtures = Directory(
    'test/fixtures',
  ).listSync().whereType<File>().where((f) => !f.path.endsWith('.json') && !f.path.endsWith('.stl'));
  for (final file in fixtures) {
    final info = readSlicedFile(file.readAsBytesSync());
    File('${file.path}.json').writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(info.toJson())}\n');
  }
}

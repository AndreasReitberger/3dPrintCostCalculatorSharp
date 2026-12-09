import 'dart:convert';
import 'dart:io';

import 'package:print3d_gcode/print3d_gcode.dart';

/// Prints what print3d_gcode reads from the files given as arguments.
void main(List<String> args) {
  for (final path in args) {
    final info = readSlicedFile(File(path).readAsBytesSync(), simulate: true);
    stdout.writeln('$path\n${const JsonEncoder.withIndent('  ').convert(info.toJson())}');
  }
}

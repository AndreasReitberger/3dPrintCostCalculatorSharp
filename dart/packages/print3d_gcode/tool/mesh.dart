import 'dart:io';

import 'package:print3d_gcode/print3d_gcode.dart';

/// Prints the mesh info of the STL or 3MF files given as arguments.
void main(List<String> args) {
  for (final path in args) {
    stdout.writeln('$path: ${readMesh(File(path).readAsBytesSync())}');
  }
}

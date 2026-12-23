import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:print3d_gcode/print3d_gcode.dart';
import 'package:test/test.dart';

/// The 12 triangles of a cube from 0 to [s], outward normals.
List<List<double>> _cube(double s) {
  final p = [
    [0.0, 0.0, 0.0], [s, 0.0, 0.0], [s, s, 0.0], [0.0, s, 0.0], //
    [0.0, 0.0, s], [s, 0.0, s], [s, s, s], [0.0, s, s],
  ];
  const faces = [
    [0, 2, 1], [0, 3, 2], [4, 5, 6], [4, 6, 7], [0, 1, 5], [0, 5, 4], //
    [1, 2, 6], [1, 6, 5], [2, 3, 7], [2, 7, 6], [3, 0, 4], [3, 4, 7],
  ];
  return [
    for (final f in faces) [...p[f[0]], ...p[f[1]], ...p[f[2]]],
  ];
}

Uint8List _binaryStl(List<List<double>> triangles) {
  final data = ByteData(84 + triangles.length * 50)..setUint32(80, triangles.length, Endian.little);
  for (final (t, tri) in triangles.indexed) {
    for (final (k, v) in tri.indexed) {
      data.setFloat32(84 + t * 50 + 12 + k * 4, v, Endian.little);
    }
  }
  return data.buffer.asUint8List();
}

Uint8List _asciiStl(List<List<double>> triangles) {
  final b = StringBuffer('solid cube\n');
  for (final t in triangles) {
    b.writeln('facet normal 0 0 0\n outer loop');
    for (var i = 0; i < 9; i += 3) {
      b.writeln('  vertex ${t[i]} ${t[i + 1]} ${t[i + 2]}');
    }
    b.writeln(' endloop\nendfacet');
  }
  b.writeln('endsolid cube');
  return Uint8List.fromList(utf8.encode(b.toString()));
}

/// A UV sphere of [r] with [n] segments.
List<List<double>> _sphere(double r, int n) {
  List<double> at(int i, int j) {
    final theta = math.pi * i / n, phi = 2 * math.pi * j / n;
    return [r * math.sin(theta) * math.cos(phi), r * math.sin(theta) * math.sin(phi), r * math.cos(theta)];
  }

  return [
    for (var i = 0; i < n; i++)
      for (var j = 0; j < n; j++) ...[
        [...at(i, j), ...at(i + 1, j), ...at(i + 1, j + 1)],
        [...at(i, j), ...at(i + 1, j + 1), ...at(i, j + 1)],
      ],
  ];
}

Uint8List _file(String name) => File('test/fixtures/$name').readAsBytesSync();

void main() {
  test('binary and ASCII STL of a cube', () {
    for (final bytes in [_binaryStl(_cube(10)), _asciiStl(_cube(10))]) {
      final mesh = readMesh(bytes);
      expect(mesh.triangleCount, 12);
      expect(mesh.volumeCm3, closeTo(1, 1e-9));
      expect(mesh.areaMm2, closeTo(600, 1e-6));
      expect(mesh.size, [10, 10, 10]);
    }
    expect(readMesh(_binaryStl(_cube(10))).format, MeshFormat.stlBinary);
    expect(readMesh(_asciiStl(_cube(10))).format, MeshFormat.stlAscii);
  });

  test('inverted normals still give a positive volume', () {
    final inverted = [
      for (final t in _cube(10)) [...t.sublist(0, 3), ...t.sublist(6, 9), ...t.sublist(3, 6)],
    ];
    expect(readMesh(_binaryStl(inverted)).volumeCm3, closeTo(1, 1e-9));
  });

  test('a sphere approximation comes close to 4/3 π r³', () {
    final mesh = readMesh(_binaryStl(_sphere(10, 64)));
    expect(mesh.volumeMm3, closeTo(4 / 3 * math.pi * 1000, 4 / 3 * math.pi * 1000 * 0.01));
  });

  test('3MF with units, components and build transforms', () {
    final cube = _cube(1);
    final vertices = StringBuffer();
    final triangles = StringBuffer();
    for (final (t, tri) in cube.indexed) {
      for (var i = 0; i < 9; i += 3) {
        vertices.write('<vertex x="${tri[i]}" y="${tri[i + 1]}" z="${tri[i + 2]}"/>');
      }
      triangles.write('<triangle v1="${t * 3}" v2="${t * 3 + 1}" v3="${t * 3 + 2}"/>');
    }
    // A 1 cm cube, used by a component scaled by 2 and placed twice.
    final model =
        '''
<model unit="centimeter" xmlns="http://schemas.microsoft.com/3dmanufacturing/core/2015/02">
 <resources>
  <object id="1" type="model"><mesh><vertices>$vertices</vertices><triangles>$triangles</triangles></mesh></object>
  <object id="2" type="model"><components><component objectid="1" transform="2 0 0 0 2 0 0 0 2 0 0 0"/></components></object>
 </resources>
 <build>
  <item objectid="2" transform="1 0 0 0 1 0 0 0 1 10 10 0"/>
  <item objectid="1"/>
 </build>
</model>''';
    final archive = Archive()..add(ArchiveFile.bytes('3D/3dmodel.model', utf8.encode(model)));
    final mesh = readMesh(ZipEncoder().encodeBytes(archive));
    expect(mesh.format, MeshFormat.threeMf);
    expect(mesh.triangleCount, 24);
    // 2 cm cube (8 cm³) and 1 cm cube (1 cm³).
    expect(mesh.volumeCm3, closeTo(9, 1e-6));
    expect(mesh.min, [0, 0, 0]);
    // The 2 cm cube moved by 10 cm in x and y.
    expect(mesh.max, [120, 120, 20]);
  });

  test('3MF files that unpack to too much are refused', () {
    final model = '<model><build></build></model>${' ' * 100000}';
    Uint8List zip([int copies = 1]) {
      final archive = Archive()
        ..add(ArchiveFile.bytes('3D/3dmodel.model', utf8.encode(model)))
        ..add(ArchiveFile.bytes('Metadata/plate_1.gcode', utf8.encode('; a')));
      for (var i = 1; i < copies; i++) {
        archive.add(ArchiveFile.bytes('3D/Objects/$i.model', utf8.encode(model)));
      }
      return ZipEncoder().encodeBytes(archive);
    }

    final size = model.length;
    expect(readMesh(zip(), maxUnpackedBytes: size).triangleCount, 0);
    expect(parseThreeMf(zip(), maxUnpackedBytes: size).format, SlicedFileFormat.threeMf);
    expect(() => readMesh(zip(), maxUnpackedBytes: size - 1), throwsFormatException);
    expect(() => parseThreeMf(zip(), maxUnpackedBytes: size - 1), throwsFormatException);

    // Many files together.
    expect(readMesh(zip(4), maxUnpackedBytes: size).triangleCount, 0);
    expect(() => readMesh(zip(5), maxUnpackedBytes: size), throwsFormatException);

    // A forged size: the archive declares 10 bytes for the model.
    final forged = zip();
    final data = ByteData.sublistView(forged);
    var patched = 0;
    for (var i = 0; i + 4 <= forged.length; i++) {
      if (data.getUint32(i, Endian.little) == size) {
        data.setUint32(i, 10, Endian.little);
        patched++;
      }
    }
    expect(patched, greaterThan(0));
    expect(() => readMesh(forged), throwsFormatException);
  });

  test('other files are refused', () {
    expect(() => readMesh(Uint8List.fromList(utf8.encode('G1 X10\n'))), throwsFormatException);
  });

  group('the calibration cube of PrusaSlicer 2.9.4', () {
    final stl = readMesh(_file('xyz_cube.stl'));
    final project = readMesh(_file('prusaslicer_project_xyz_cube.3mf'));
    final sliced = readSlicedFile(_file('prusaslicer_xl_xyz_cube.bgcode'));

    test('STL and 3MF have the same mesh', () {
      expect(stl.triangleCount, 136);
      expect(project.triangleCount, 136);
      expect(stl.volumeCm3, closeTo(7.788, 0.001));
      expect(project.volumeCm3, closeTo(stl.volumeCm3, 1e-6));
      expect(stl.size, [20, 20, 20]);
    });

    test('the estimates come within 10 % of the slicer (15 % infill)', () {
      final material = estimateMaterialVolume(stl.volumeCm3);
      final slicedVolume = sliced.filaments.single.volumeCm3!;
      expect(material, closeTo(slicedVolume, slicedVolume * 0.1));
      final weight = estimateWeight(material, density: 1.28);
      expect(weight, closeTo(sliced.totalWeightG!, sliced.totalWeightG! * 0.1));
      final hours = estimatePrintTime(material);
      expect(hours, closeTo(sliced.printTimeHours!, sliced.printTimeHours! * 0.1));
    });
  });

  test('estimate formulas', () {
    expect(estimateMaterialVolume(10, infill: 0.2, wallShare: 0.5), closeTo(6, 1e-9));
    expect(estimateMaterialVolume(10, infill: 1, wallShare: 0), 10);
    expect(estimateMaterialVolume(10, infill: 2, wallShare: -1), 10);
    expect(estimateWeight(6, density: 1.24), closeTo(7.44, 1e-9));
    expect(estimatePrintTime(20, throughputCm3PerHour: 10), 2);
    expect(estimatePrintTime(20, throughputCm3PerHour: 0), 0);
  });
}

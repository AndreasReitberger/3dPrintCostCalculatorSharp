import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:meta/meta.dart';

import 'three_mf.dart' show isZip;
import 'unpack.dart';

/// The container format of a model file.
enum MeshFormat { stlBinary, stlAscii, threeMf }

/// A triangle mesh of a model file, in millimetres.
@immutable
class MeshInfo {
  const MeshInfo({
    required this.format,
    required this.triangles,
    required this.volumeMm3,
    required this.areaMm2,
    required this.min,
    required this.max,
  });

  /// Builds the info of [triangles]: 9 numbers (3 corners × x, y, z) per
  /// triangle, in millimetres.
  factory MeshInfo.of(MeshFormat format, Float32List triangles) {
    var volume = 0.0;
    var area = 0.0;
    final min = [double.infinity, double.infinity, double.infinity];
    final max = [double.negativeInfinity, double.negativeInfinity, double.negativeInfinity];
    for (var i = 0; i + 8 < triangles.length; i += 9) {
      final ax = triangles[i], ay = triangles[i + 1], az = triangles[i + 2];
      final bx = triangles[i + 3], by = triangles[i + 4], bz = triangles[i + 5];
      final cx = triangles[i + 6], cy = triangles[i + 7], cz = triangles[i + 8];
      // Signed volume of the tetrahedron with the origin.
      volume += (ax * (by * cz - bz * cy) - ay * (bx * cz - bz * cx) + az * (bx * cy - by * cx)) / 6;
      final ux = bx - ax, uy = by - ay, uz = bz - az;
      final vx = cx - ax, vy = cy - ay, vz = cz - az;
      final nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx;
      area += math.sqrt(nx * nx + ny * ny + nz * nz) / 2;
      for (var k = 0; k < 9; k++) {
        final axis = k % 3;
        final v = triangles[i + k].toDouble();
        if (v < min[axis]) min[axis] = v;
        if (v > max[axis]) max[axis] = v;
      }
    }
    final empty = triangles.length < 9;
    return MeshInfo(
      format: format,
      triangles: triangles,
      // Meshes with inverted normals give a negative sum.
      volumeMm3: volume.abs(),
      areaMm2: area,
      min: empty ? const [0, 0, 0] : List.unmodifiable(min),
      max: empty ? const [0, 0, 0] : List.unmodifiable(max),
    );
  }

  final MeshFormat format;

  /// 9 numbers per triangle: the corners' x, y, z in millimetres.
  final Float32List triangles;

  final double volumeMm3;
  final double areaMm2;

  /// Corners of the bounding box, `[x, y, z]` in millimetres.
  final List<double> min;
  final List<double> max;

  int get triangleCount => triangles.length ~/ 9;

  /// Volume in cm³, as `File3d.volume` expects it.
  double get volumeCm3 => volumeMm3 / 1000;

  /// Size of the bounding box, `[x, y, z]` in millimetres.
  List<double> get size => [for (var i = 0; i < 3; i++) max[i] - min[i]];

  Map<String, Object?> toJson() => {
    'format': format.name,
    'triangles': triangleCount,
    'volumeCm3': double.parse(volumeCm3.toStringAsFixed(4)),
    'areaMm2': double.parse(areaMm2.toStringAsFixed(2)),
    'size': [for (final s in size) double.parse(s.toStringAsFixed(3))],
  };

  @override
  String toString() => 'MeshInfo(${toJson()})';
}

/// File name endings [readMesh] reads.
const meshFileExtensions = ['stl', '3mf'];

/// Reads the mesh of an STL (binary or ASCII) or 3MF file; the format is
/// found from the content. Large files take a moment: run it in an isolate.
///
/// Throws a [FormatException] for other files and for a 3MF archive with a
/// file larger than [maxUnpackedBytes].
MeshInfo readMesh(Uint8List bytes, {int maxUnpackedBytes = defaultMaxUnpackedBytes}) {
  if (isZip(bytes)) return MeshInfo.of(MeshFormat.threeMf, _threeMfTriangles(bytes, maxUnpackedBytes));
  if (_isBinaryStl(bytes)) return MeshInfo.of(MeshFormat.stlBinary, _binaryStl(bytes));
  final head = ascii.decode(bytes.sublist(0, math.min(bytes.length, 512)), allowInvalid: true).trimLeft();
  if (head.toLowerCase().startsWith('solid')) {
    return MeshInfo.of(MeshFormat.stlAscii, _asciiStl(utf8.decode(bytes, allowMalformed: true)));
  }
  throw const FormatException('Not an STL or 3MF file');
}

/// Binary STL: 80 byte header, triangle count, 50 bytes per triangle. Some
/// exporters start the header with "solid" too, so the size decides.
bool _isBinaryStl(Uint8List bytes) {
  if (bytes.length < 84) return false;
  final count = ByteData.sublistView(bytes).getUint32(80, Endian.little);
  return bytes.length == 84 + count * 50 || (bytes.length > 84 + count * 50 && count > 0 && !_startsWithSolid(bytes));
}

bool _startsWithSolid(Uint8List bytes) =>
    ascii.decode(bytes.sublist(0, 5), allowInvalid: true).toLowerCase() == 'solid';

Float32List _binaryStl(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  final count = math.min(data.getUint32(80, Endian.little), (bytes.length - 84) ~/ 50);
  final out = Float32List(count * 9);
  for (var t = 0; t < count; t++) {
    final offset = 84 + t * 50 + 12; // after the normal
    for (var k = 0; k < 9; k++) {
      out[t * 9 + k] = data.getFloat32(offset + k * 4, Endian.little);
    }
  }
  return out;
}

final _asciiVertex = RegExp(r'vertex\s+(\S+)\s+(\S+)\s+(\S+)', caseSensitive: false);

Float32List _asciiStl(String text) {
  final values = <double>[];
  for (final m in _asciiVertex.allMatches(text)) {
    for (var g = 1; g <= 3; g++) {
      values.add(double.tryParse(m.group(g)!) ?? 0);
    }
  }
  final usable = values.length - values.length % 9;
  return Float32List.fromList(values.sublist(0, usable));
}

// --- 3MF ---------------------------------------------------------------

final _attribute = RegExp(r'([\w:]+)\s*=\s*"([^"]*)"');
final _object = RegExp(r'<object\b([^>]*)>([\s\S]*?)</object>');
final _vertex = RegExp(r'<vertex\b([^>]*?)/?>');
final _triangle = RegExp(r'<triangle\b([^>]*?)/?>');
final _component = RegExp(r'<component\b([^>]*?)/?>');
final _item = RegExp(r'<item\b([^>]*?)/?>');
final _unit = RegExp(r'<model\b[^>]*\bunit\s*=\s*"([^"]+)"');

Map<String, String> _attributes(String text) => {for (final m in _attribute.allMatches(text)) m.group(1)!: m.group(2)!};

const _unitScale = {
  'micron': 0.001,
  'millimeter': 1.0,
  'centimeter': 10.0,
  'inch': 25.4,
  'foot': 304.8,
  'meter': 1000.0,
};

/// A 3MF transform: 12 numbers `m00 m01 m02 m10 … m32`, points are row
/// vectors (x' = x·m00 + y·m10 + z·m20 + m30).
typedef _Matrix = List<double>;

const _Matrix _identity = [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0];

_Matrix _matrix(String? text) {
  if (text == null) return _identity;
  final v = text.trim().split(RegExp(r'\s+')).map(double.tryParse).toList();
  if (v.length != 12 || v.contains(null)) return _identity;
  return v.cast<double>();
}

/// [a] applied first, then [b].
_Matrix _multiply(_Matrix a, _Matrix b) => [
  for (var r = 0; r < 4; r++)
    for (var c = 0; c < 3; c++)
      (r < 3 ? 0.0 : b[9 + c]) + a[r * 3] * b[c] + a[r * 3 + 1] * b[3 + c] + a[r * 3 + 2] * b[6 + c],
];

class _Object {
  _Object(this.vertices, this.triangles, this.components);
  final List<double> vertices;
  final List<int> triangles;
  final List<({String key, _Matrix transform})> components;
}

Float32List _threeMfTriangles(Uint8List bytes, int maxUnpackedBytes) {
  final archive = LimitedZip(bytes, maxUnpackedBytes: maxUnpackedBytes);
  final objects = <String, _Object>{};
  String? rootPath;
  var build = '';
  var scale = 1.0;

  for (final file in archive.files) {
    if (!file.name.toLowerCase().endsWith('.model')) continue;
    final path = '/${file.name}';
    final xml = utf8.decode(archive.read(file), allowMalformed: true);
    final fileScale = _unitScale[_unit.firstMatch(xml)?.group(1)?.toLowerCase()] ?? 1;
    final buildStart = xml.indexOf('<build');
    if (buildStart >= 0) {
      if (rootPath == null || file.name.toLowerCase() == '3d/3dmodel.model') {
        rootPath = path;
        scale = fileScale;
        build = xml.substring(buildStart);
      }
    }
    for (final o in _object.allMatches(xml)) {
      final attributes = _attributes(o.group(1)!);
      final id = attributes['id'];
      if (id == null) continue;
      final body = o.group(2)!;
      final vertices = <double>[];
      for (final v in _vertex.allMatches(body)) {
        final a = _attributes(v.group(1)!);
        vertices
          ..add((double.tryParse(a['x'] ?? '') ?? 0) * fileScale)
          ..add((double.tryParse(a['y'] ?? '') ?? 0) * fileScale)
          ..add((double.tryParse(a['z'] ?? '') ?? 0) * fileScale);
      }
      final triangles = <int>[];
      for (final t in _triangle.allMatches(body)) {
        final a = _attributes(t.group(1)!);
        final v1 = int.tryParse(a['v1'] ?? ''), v2 = int.tryParse(a['v2'] ?? ''), v3 = int.tryParse(a['v3'] ?? '');
        if (v1 == null || v2 == null || v3 == null) continue;
        triangles.addAll([v1, v2, v3]);
      }
      final components = [
        for (final c in _component.allMatches(body))
          if (_attributes(c.group(1)!) case final a when a['objectid'] != null)
            (key: '${a['p:path'] ?? path}#${a['objectid']}', transform: _matrix(a['transform'])),
      ];
      objects['$path#$id'] = _Object(vertices, triangles, components);
    }
  }
  if (rootPath == null) throw const FormatException('3MF without build');

  final out = <double>[];
  void emit(String key, _Matrix transform, int depth) {
    final object = objects[key];
    if (object == null || depth > 16) return;
    final v = object.vertices;
    final t = transform;
    for (final index in object.triangles) {
      if (index * 3 + 2 >= v.length) {
        out.addAll(const [0, 0, 0]);
        continue;
      }
      final x = v[index * 3], y = v[index * 3 + 1], z = v[index * 3 + 2];
      out
        ..add(x * t[0] + y * t[3] + z * t[6] + t[9] * scale)
        ..add(x * t[1] + y * t[4] + z * t[7] + t[10] * scale)
        ..add(x * t[2] + y * t[5] + z * t[8] + t[11] * scale);
    }
    for (final c in object.components) {
      emit(c.key, _multiply(c.transform, transform), depth + 1);
    }
  }

  for (final item in _item.allMatches(build)) {
    final a = _attributes(item.group(1)!);
    final id = a['objectid'];
    if (id == null) continue;
    emit('${a['p:path'] ?? rootPath}#$id', _matrix(a['transform']), 0);
  }
  return Float32List.fromList(out);
}

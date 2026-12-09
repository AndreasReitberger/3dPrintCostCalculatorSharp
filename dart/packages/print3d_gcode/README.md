# print3d_gcode

Reads print time, filament usage and metadata from sliced files, so the 3D
Print Cost Calculator can fill in a print without typing. Pure Dart, no
Flutter dependency.

| Format | What is read |
| --- | --- |
| `.gcode` | Comments at the start and end (first and last 256 KB) |
| `.bgcode` (Prusa binary G-code) | Metadata blocks and PNG thumbnails; G-code blocks are skipped |
| `.3mf`, `.gcode.3mf` | `slice_info.config`, plate G-code, project settings, thumbnails |

Slicers: PrusaSlicer, SuperSlicer, OrcaSlicer, Bambu Studio, Cura (Marlin and
Griffin flavour), Creality Print, Simplify3D, ideaMaker.

## Usage

```dart
import 'dart:io';

import 'package:print3d_gcode/print3d_gcode.dart';

final info = readSlicedFile(File('cube.bgcode').readAsBytesSync());
print(info.slicer); // PrusaSlicer
print(info.printTime); // 0:22:06.000000
for (final f in info.filaments) {
  print('${f.type} ${f.weightG} g'); // FLEX 4.53 g
}
```

Files without a print time estimate can be simulated with
`readSlicedFile(bytes, simulate: true)`: this walks all moves, so run it in an
isolate (`Isolate.run`). Cura writes no weight: use
`SlicedFilament.weightFor(defaultDensity: …)` with the density of the material.

## Models (STL, 3MF)

`readMesh(bytes)` reads STL (binary and ASCII) and 3MF meshes (units,
components and build transforms) and gives volume, surface, bounding box and
the triangles. For quick quotes without slicing:

```dart
final mesh = readMesh(File('cube.stl').readAsBytesSync());
final material = estimateMaterialVolume(mesh.volumeCm3, infill: 0.15); // cm³
final grams = estimateWeight(material, density: 1.24);
final hours = estimatePrintTime(material, throughputCm3PerHour: 10);
```

The estimates assume solid walls (`wallShare`, default 35 % of the model
volume) and the infill for the rest; they come within 10 % of PrusaSlicer for
the calibration cube, but are no replacement for slicing.

## Tests

`test/fixtures` holds one file per slicer and the expected result next to it
(`<file>.json`). The calibration cube `.bgcode`, `.3mf` and `.stl` are real files of
PrusaSlicer 2.9.4; the text G-code files keep only the comments of the
slicers. After a change of the parser, run `dart run tool/update_expected.dart`
and review the diff. `dart run tool/read.dart <files>` prints what is read.

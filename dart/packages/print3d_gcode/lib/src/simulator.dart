import 'dart:convert';
import 'dart:math' as math;

/// Result of [simulateGcode].
class GcodeSimulation {
  const GcodeSimulation({required this.printTime, required this.filamentLengthsMm});

  final Duration printTime;

  /// Extruded filament per tool (`T0`, `T1`, …) in mm.
  final List<double> filamentLengthsMm;
}

/// Estimates the print time by walking all moves of [gcode]: every `G0`-`G3`
/// move accelerates to its feedrate and brakes again (trapezoid profile, no
/// look-ahead), `G4` dwells add their time. Accelerations come from `M204`,
/// else [defaultAcceleration] (mm/s²).
///
/// Slower and less exact than the estimate of a slicer; meant for files
/// without one. Run it in an isolate for large files.
GcodeSimulation simulateGcode(String gcode, {double defaultAcceleration = 1500}) {
  var absolute = true;
  var absoluteE = true;
  var x = 0.0, y = 0.0, z = 0.0, e = 0.0;
  var feed = 1500.0; // mm/min
  var acceleration = defaultAcceleration;
  var tool = 0;
  final lengths = <double>[0];
  var seconds = 0.0;

  for (final raw in const LineSplitter().convert(gcode)) {
    final comment = raw.indexOf(';');
    final line = (comment >= 0 ? raw.substring(0, comment) : raw).trim().toUpperCase();
    if (line.isEmpty) continue;
    final words = line.split(RegExp(r'\s+'));
    final command = words.first;
    double? arg(String letter) {
      for (final w in words.skip(1)) {
        if (w.startsWith(letter)) return double.tryParse(w.substring(1));
      }
      return null;
    }

    if (command.startsWith('T') && int.tryParse(command.substring(1)) != null) {
      tool = int.parse(command.substring(1));
      while (lengths.length <= tool) {
        lengths.add(0);
      }
      continue;
    }
    switch (command) {
      case 'G90':
        absolute = true;
        absoluteE = true;
      case 'G91':
        absolute = false;
        absoluteE = false;
      case 'M82':
        absoluteE = true;
      case 'M83':
        absoluteE = false;
      case 'G92':
        x = arg('X') ?? x;
        y = arg('Y') ?? y;
        z = arg('Z') ?? z;
        e = arg('E') ?? e;
      case 'M204':
        acceleration = arg('P') ?? arg('S') ?? acceleration;
      case 'G4':
        seconds += (arg('P') ?? 0) / 1000 + (arg('S') ?? 0);
      case 'G0' || 'G1' || 'G2' || 'G3' || 'G00' || 'G01' || 'G02' || 'G03':
        feed = arg('F') ?? feed;
        double target(String letter, double current) {
          final v = arg(letter);
          if (v == null) return current;
          return absolute ? v : current + v;
        }

        final nx = target('X', x), ny = target('Y', y), nz = target('Z', z);
        final eArg = arg('E');
        final de = eArg == null ? 0.0 : (absoluteE ? eArg - e : eArg);
        var distance = math.sqrt(math.pow(nx - x, 2) + math.pow(ny - y, 2) + math.pow(nz - z, 2));
        if (command.endsWith('2') || command.endsWith('3')) {
          // Arcs: about the length of a half circle between the end points.
          distance *= math.pi / 2;
        }
        if (distance == 0) distance = de.abs();
        seconds += _moveTime(distance, feed / 60, acceleration);
        lengths[tool] += de;
        x = nx;
        y = ny;
        z = nz;
        e = absoluteE ? (eArg ?? e) : e + de;
    }
  }
  return GcodeSimulation(
    printTime: Duration(milliseconds: (seconds * 1000).round()),
    filamentLengthsMm: [for (final l in lengths) l < 0 ? 0 : l],
  );
}

double _moveTime(double distance, double speed, double acceleration) {
  if (distance <= 0 || speed <= 0) return 0;
  if (acceleration <= 0) return distance / speed;
  final rampDistance = speed * speed / acceleration; // up and down
  if (distance >= rampDistance) return distance / speed + speed / acceleration;
  return 2 * math.sqrt(distance / acceleration);
}

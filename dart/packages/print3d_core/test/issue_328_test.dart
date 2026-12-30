// #328: a file without volume and weight must not lower the costs.
import 'package:print3d_core/print3d_core.dart';
import 'package:test/test.dart';

void main() {
  const pla = Material3d(id: 'm1', density: 1.24);
  double weight(File3dWeight weight, {double volume = 0}) =>
      fileMaterialWeight(File3d(id: 'f1', weight: weight, volume: volume), pla);

  test('a file without volume and weight needs no material', () {
    expect(weight(File3dWeight.unknown), 0);
    expect(weight(const File3dWeight(weight: 0)), 0);
  });

  test('the volume goes before the weight', () {
    expect(weight(const File3dWeight(weight: 50)), 50);
    expect(weight(const File3dWeight(weight: 50), volume: 10), closeTo(12.4, 1e-9));
  });
}

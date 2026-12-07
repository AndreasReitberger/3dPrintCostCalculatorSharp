// #283: material shares that add up to 100 % must not fail because of a
// rounding error.
import 'package:print3d_core/print3d_core.dart';
import 'package:test/test.dart';

Calculation3d _calculation(List<double> shares) => Calculation3d(
  id: 'c1',
  printInfos: [
    Print3dInfo(
      id: 'i1',
      printer: const Printer3d(
        id: 'p1',
        model: 'MK4',
        hourlyMachineRate: HourlyMachineRate(id: 'r1', fixMachineHourRate: 1),
      ),
      materials: [
        for (var i = 0; i < shares.length; i++)
          Material3dUsage(
            id: 'mu$i',
            percentageValue: shares[i],
            material: Material3d(id: 'm$i', name: 'M$i', density: 1, unitPrice: 10),
          ),
      ],
      // 100 cm³ at 1 g/cm³ = 100 g
      fileUsage: const File3dUsage(
        id: 'u1',
        file: File3d(id: 'f1', fileName: 'part.gcode', printTime: 1, volume: 100),
      ),
    ),
  ],
);

void main() {
  test('shares with a rounding error are accepted', () {
    expect(0.34 + 0.56 + 0.1, greaterThan(1), reason: 'precondition');
    final r = CostCalculator.calculate(_calculation([0.34, 0.56, 0.1]));
    // 100 g at 10 €/kg = 1 € material, 1 € machine
    expect(r.totalMaterialUsed, closeTo(100, 1e-9));
    expect(r.totalCosts, closeTo(2, 1e-9));
  });

  test('shares above 1 are rejected', () {
    expect(() => CostCalculator.calculate(_calculation([0.7, 0.5])), throwsA(isA<MaterialShareException>()));
    expect(() => CostCalculator.calculate(_calculation([1.001])), throwsA(isA<MaterialShareException>()));
  });

  test('missing shares are rejected', () {
    expect(() => CostCalculator.calculate(_calculation([])), throwsA(isA<MaterialShareException>()));
  });
}

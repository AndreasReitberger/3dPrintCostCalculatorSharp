// #280: print infos that use the same file must only price and add a margin
// on their own lines.
import 'package:print3d_core/print3d_core.dart';
import 'package:test/test.dart';

// Material is free, so only machine costs count
const _pla = Material3d(id: 'm1', name: 'PLA', unitPrice: 0);

Print3dInfo _info(String id, File3d file, double machineHourRate) => Print3dInfo(
  id: id,
  printer: Printer3d(
    id: 'p$id',
    model: 'Printer $id',
    hourlyMachineRate: HourlyMachineRate(id: 'r$id', fixMachineHourRate: machineHourRate),
  ),
  materials: [Material3dUsage(id: 'mu$id', material: _pla)],
  fileUsage: File3dUsage(id: 'u$id', file: file),
);

/// The same file (1 h) printed on two printers: 1 €/h and 2 €/h.
Calculation3d _calculation({bool sameFile = true}) {
  const file = File3d(id: 'f1', fileName: 'part.gcode', printTime: 1);
  const other = File3d(id: 'f2', fileName: 'other.gcode', printTime: 1);
  return Calculation3d(
    id: 'c1',
    rates: const [CalculationAttribute(type: CalculationAttributeType.margin, value: 10, isPercentageValue: true)],
    printInfos: [_info('1', file, 1), _info('2', sameFile ? file : other, 2)],
  );
}

void main() {
  test('each print info prices only its own print time', () {
    final r = CostCalculator.calculate(_calculation());
    // 1 h × 1 €/h + 1 h × 2 €/h
    expect(r.getTotalCosts(type: CalculationAttributeType.machine), closeTo(3, 1e-9));
  });

  test('each print info gets the margin on its own costs', () {
    final r = CostCalculator.calculate(_calculation());
    // 10 % of 1 € + 10 % of 2 €
    expect(r.getTotalCosts(type: CalculationAttributeType.margin), closeTo(0.3, 1e-9));
    expect(r.totalCosts, closeTo(3.3, 1e-9));
  });

  test('distinct files give the same result', () {
    expect(CostCalculator.calculate(_calculation(sameFile: false)).totalCosts, closeTo(3.3, 1e-9));
  });

  test('the quirk reproduces C# 2.0.0', () {
    final r = CostCalculator.calculate(_calculation(), quirks: {CSharpQuirk.sameFileInSeveralPrintInfos});
    // 1 + (1 + 1) × 2 = 5 €; margin 0.1 + 10 % of (1 + 0.1 + 4) = 0.61 €
    expect(r.getTotalCosts(type: CalculationAttributeType.machine), closeTo(5, 1e-9));
    expect(r.getTotalCosts(type: CalculationAttributeType.margin), closeTo(0.61, 1e-9));
    expect(CostCalculator.calculate(_calculation(), legacyCompatible: true).totalCosts, closeTo(5.61, 1e-9));
  });
}

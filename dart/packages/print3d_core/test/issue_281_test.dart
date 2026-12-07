// #281: the margin on a handling fee applied once per project must respect
// `skipForCalculation` of the margin.
import 'package:print3d_core/print3d_core.dart';
import 'package:test/test.dart';

Calculation3d _calculation({required bool skipMargin}) => Calculation3d(
  id: 'c1',
  rates: [
    // 5 € once per project
    const CalculationAttribute(attribute: 'HandlingFee', type: CalculationAttributeType.handlingFee, value: 5),
    CalculationAttribute(
      type: CalculationAttributeType.margin,
      value: 50,
      isPercentageValue: true,
      skipForCalculation: skipMargin,
    ),
  ],
  printInfos: const [
    // 2 h at 1.5 €/h: 3 € machine costs, free material
    Print3dInfo(
      id: 'i1',
      printer: Printer3d(
        id: 'p1',
        model: 'MK4',
        hourlyMachineRate: HourlyMachineRate(id: 'r1', fixMachineHourRate: 1.5),
      ),
      materials: [
        Material3dUsage(
          id: 'mu1',
          material: Material3d(id: 'm1', name: 'PLA', unitPrice: 0),
        ),
      ],
      fileUsage: File3dUsage(
        id: 'u1',
        file: File3d(id: 'f1', fileName: 'part.gcode', printTime: 2),
      ),
    ),
  ],
);

void main() {
  test('a skipped margin is not added to the project fee', () {
    final r = CostCalculator.calculate(_calculation(skipMargin: true));
    expect(r.getTotalCosts(type: CalculationAttributeType.margin), 0);
    expect(r.totalCosts, closeTo(8, 1e-9));
  });

  test('the margin is added to the project fee', () {
    final r = CostCalculator.calculate(_calculation(skipMargin: false));
    // 50 % of 3 € (file) + 50 % of 5 € (project fee)
    expect(r.getTotalCosts(type: CalculationAttributeType.margin), closeTo(4, 1e-9));
    expect(r.totalCosts, closeTo(12, 1e-9));
  });

  test('the quirk reproduces C# 2.0.0', () {
    final r = CostCalculator.calculate(
      _calculation(skipMargin: true),
      quirks: {CSharpQuirk.projectFeeMarginIgnoresSkip},
    );
    expect(r.getTotalCosts(type: CalculationAttributeType.margin), closeTo(2.5, 1e-9));
    expect(
      CostCalculator.calculate(_calculation(skipMargin: true), legacyCompatible: true).totalCosts,
      closeTo(10.5, 1e-9),
    );
  });
}

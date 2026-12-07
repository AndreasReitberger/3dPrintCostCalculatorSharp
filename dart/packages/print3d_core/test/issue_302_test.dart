// #302: `applyMarginToProjectCosts` also applies the margin to the project-level
// costs (worksteps per job, items not linked to a file, general procedure additions).
import 'package:print3d_core/print3d_core.dart';
import 'package:test/test.dart';

Calculation3d _calculation({bool applyMarginToProjectCosts = false, bool skipMargin = false}) => Calculation3d(
  id: 'c1',
  applyMarginToProjectCosts: applyMarginToProjectCosts,
  rates: [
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
  // 10 € once per job
  workstepUsages: const [
    WorkstepUsage(
      id: 'w1',
      workstep: Workstep(id: 'ws1', name: 'Setup', price: 10, calculationType: CalculationType.perJob),
      usageParameter: WorkstepUsageParameter(value: 1),
    ),
  ],
  // 2 × 1 € not linked to a file
  additionalItems: const [
    Item3dUsage(
      id: 'a1',
      item: Item3d(id: 'it1', name: 'Box', packagePrice: 10, packageSize: 10),
      quantity: 2,
    ),
  ],
);

double _margin(CalculationResult r) => r.getTotalCosts(type: CalculationAttributeType.margin);

void main() {
  test('project costs have no margin by default', () {
    final c = _calculation();
    expect(c.applyMarginToProjectCosts, isFalse);
    final r = CostCalculator.calculate(c);
    expect(_margin(r), closeTo(1.5, 1e-9));
    expect(r.totalCosts, closeTo(16.5, 1e-9));
  });

  test('the margin is applied to the project costs', () {
    final r = CostCalculator.calculate(_calculation(applyMarginToProjectCosts: true));
    // 50 % of 3 € (file) + 50 % of 12 € (workstep + item)
    expect(_margin(r), closeTo(7.5, 1e-9));
    expect(r.totalCosts, closeTo(22.5, 1e-9));
  });

  test('excluded worksteps get no project margin', () {
    final r = CostCalculator.calculate(
      _calculation(
        applyMarginToProjectCosts: true,
      ).copyWith(applyEnhancedMarginSettings: true, excludeWorkstepsFromMarginCalculation: true),
    );
    expect(_margin(r), closeTo(2.5, 1e-9));
    expect(r.totalCosts, closeTo(17.5, 1e-9));
  });

  test('a skipped margin is not applied to the project costs', () {
    final r = CostCalculator.calculate(_calculation(applyMarginToProjectCosts: true, skipMargin: true));
    expect(_margin(r), 0);
    expect(r.totalCosts, closeTo(15, 1e-9));
  });

  test('the option survives a JSON round trip', () {
    final c = _calculation(applyMarginToProjectCosts: true);
    expect(Calculation3d.fromJson(c.toJson()).applyMarginToProjectCosts, isTrue);
    expect(Calculation3d.fromJson(const {'id': 'x'}).applyMarginToProjectCosts, isFalse);
  });
}

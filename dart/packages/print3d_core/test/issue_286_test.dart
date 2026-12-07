// #286: a package size or package quantity of 0 must not divide by zero.
import 'package:print3d_core/print3d_core.dart';
import 'package:test/test.dart';

void main() {
  test('a material without package size has no price', () {
    const c = Calculation3d(
      id: 'c1',
      printInfos: [
        Print3dInfo(
          id: 'i1',
          printer: Printer3d(
            id: 'p1',
            model: 'MK4',
            hourlyMachineRate: HourlyMachineRate(id: 'r1', fixMachineHourRate: 1),
          ),
          materials: [
            Material3dUsage(
              id: 'mu1',
              material: Material3d(id: 'm1', name: 'PLA', density: 1, unitPrice: 25, packageSize: 0),
            ),
          ],
          fileUsage: File3dUsage(
            id: 'u1',
            file: File3d(id: 'f1', fileName: 'part.gcode', printTime: 2, volume: 10),
          ),
        ),
      ],
    );
    final r = CostCalculator.calculate(c);
    expect(r.getTotalCosts(type: CalculationAttributeType.material), 0);
    // 2 h at 1 €/h
    expect(r.totalCosts, closeTo(2, 1e-9));
  });

  test('a procedure parameter without package quantity has no costs', () {
    const addition = ProcedureAddition(
      id: 'a1',
      parameters: [
        ProcedureCalculationParameter(type: ProcedureCalculationType.consumableGoods, price: 4, quantityInPackage: 0),
        // 20 € / 2 / 100 × 1
        ProcedureCalculationParameter(
          type: ProcedureCalculationType.replacementCosts,
          price: 20,
          quantityInPackage: 2,
          wearFactor: 1,
        ),
      ],
    );
    expect(addition.calculateCosts(), closeTo(0.1, 1e-12));
  });

  test('an item without package size has no price', () {
    expect(const Item3d(id: 'x', name: 'Sample', packagePrice: 3, packageSize: 0).pricePerPiece, 0);
    expect(const Item3d(id: 'y', name: 'Box', packagePrice: 3, packageSize: 2).pricePerPiece, 1.5);
  });
}

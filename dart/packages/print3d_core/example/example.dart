import 'package:print3d_core/print3d_core.dart';

void main() {
  final calculation = Calculation3d(
    id: newId(),
    rates: const [
      CalculationAttribute(type: CalculationAttributeType.margin, value: 10, isPercentageValue: true),
      CalculationAttribute(type: CalculationAttributeType.tax, value: 19, isPercentageValue: true),
    ],
    printInfos: [
      Print3dInfo(
        id: newId(),
        fileUsage: File3dUsage(
          id: newId(),
          file: File3d(id: newId(), fileName: 'part.gcode', volume: 10, printTime: 2),
        ),
        printer: Printer3d(
          id: newId(),
          model: 'MK4',
          hourlyMachineRate: HourlyMachineRate(id: newId(), fixMachineHourRate: 1.5),
        ),
        materials: [
          Material3dUsage(
            id: newId(),
            material: Material3d(id: newId(), name: 'PLA', density: 1.25, unitPrice: 25),
          ),
        ],
      ),
    ],
  );
  print(CostCalculator.calculate(calculation).totalCosts);
}

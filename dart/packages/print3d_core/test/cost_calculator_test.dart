import 'package:print3d_core/print3d_core.dart';
import 'package:test/test.dart';

Calculation3d _simple({List<CalculationAttribute> rates = const []}) {
  const file = File3d(id: 'f1', fileName: 'part.gcode', volume: 10, printTime: 2);
  const material = Material3d(id: 'm1', name: 'PLA', density: 1.25, unitPrice: 25);
  const printer = Printer3d(
    id: 'p1',
    model: 'MK4',
    hourlyMachineRate: HourlyMachineRate(id: 'r1', fixMachineHourRate: 1.5),
  );
  return Calculation3d(
    id: 'c1',
    rates: rates,
    printInfos: const [
      Print3dInfo(
        id: 'i1',
        fileUsage: File3dUsage(id: 'u1', file: file),
        printer: printer,
        materials: [Material3dUsage(id: 'mu1', material: material)],
      ),
    ],
  );
}

void main() {
  group('CostCalculator', () {
    test('material and machine costs', () {
      final r = CostCalculator.calculate(_simple());
      // 10 cm³ × 1.25 g/cm³ = 12.5 g at 25 €/kg
      expect(r.totalMaterialUsed, 12.5);
      expect(r.getTotalCosts(type: CalculationAttributeType.material), closeTo(0.3125, 1e-12));
      // 2 h at a fixed rate of 1.5 €/h
      expect(r.getTotalCosts(type: CalculationAttributeType.machine), closeTo(3.0, 1e-12));
      expect(r.totalCosts, closeTo(3.3125, 1e-12));
    });

    test('margin and tax are applied per file in that order', () {
      final r = CostCalculator.calculate(
        _simple(
          rates: const [
            CalculationAttribute(type: CalculationAttributeType.margin, value: 10, isPercentageValue: true),
            CalculationAttribute(type: CalculationAttributeType.tax, value: 19, isPercentageValue: true),
          ],
        ),
      );
      expect(r.getTotalCosts(type: CalculationAttributeType.margin), closeTo(0.33125, 1e-12));
      expect(r.getTotalCosts(type: CalculationAttributeType.tax), closeTo(3.64375 * 0.19, 1e-12));
      expect(r.totalCosts, closeTo(3.64375 * 1.19, 1e-12));
    });

    test('material shares above 100 % are rejected', () {
      final c = _simple();
      final info = c.printInfos.single;
      final broken = c.copyWith(
        printInfos: [
          info.copyWith(
            materials: [
              ...info.materials,
              const Material3dUsage(
                id: 'mu2',
                material: Material3d(id: 'm2'),
                percentageValue: 0.5,
              ),
            ],
          ),
        ],
      );
      expect(() => CostCalculator.calculate(broken), throwsA(isA<MaterialShareException>()));
    });

    test('each material of a file is priced once (C# issue #268)', () {
      const file = File3d(id: 'f', fileName: 'part.gcode', volume: 40, printTime: 1);
      const pla = Material3d(id: 'pla', name: 'PLA', density: 1.25, unitPrice: 25);
      const petg = Material3d(id: 'petg', name: 'PETG', density: 1.25, unitPrice: 30);
      const calc = Calculation3d(
        id: 'c',
        failRate: 10,
        printInfos: [
          Print3dInfo(
            id: 'i',
            fileUsage: File3dUsage(id: 'u', file: file),
            materials: [
              Material3dUsage(id: 'a', material: pla, percentageValue: 0.6),
              Material3dUsage(id: 'b', material: petg, percentageValue: 0.4),
            ],
          ),
        ],
      );
      final r = CostCalculator.calculate(calc);
      // 30 g PLA at 25 €/kg + 20 g PETG at 30 €/kg, each plus 10 % fail rate
      expect(r.overallMaterialCosts.map((a) => a.attribute), ['PLA', 'PLA_FailRate', 'PETG', 'PETG_FailRate']);
      expect(r.getTotalCosts(type: CalculationAttributeType.material), closeTo(1.35 * 1.1, 1e-12));
    });

    test('powder refresh uses the amount printed in the same file (C# issue #269)', () {
      const powder = Material3d(
        id: 'pa12',
        name: 'PA12',
        density: 0.95,
        unitPrice: 80,
        materialFamily: Material3dFamily.powder,
        factorLToKg: 0.45,
        procedureAttributes: [
          Material3dProcedureAttribute(id: 'r', attribute: ProcedureAttribute.materialRefreshingRatio, value: 30),
        ],
      );
      Print3dInfo info(String id, double volume) => Print3dInfo(
        id: id,
        fileUsage: File3dUsage(
          id: 'u$id',
          file: File3d(id: 'f$id', fileName: '$id.stl', volume: volume),
        ),
        materials: const [Material3dUsage(id: 'm', material: powder)],
      );
      final calc = Calculation3d(
        id: 'c',
        applyProcedureSpecificAdditions: true,
        procedure: Material3dFamily.powder,
        printInfos: [info('a', 60), info('b', 10)],
        procedureAttributes: const [
          CalculationProcedureAttribute(
            family: Material3dFamily.powder,
            attribute: ProcedureAttribute.materialRefreshingRatio,
            level: CalculationLevel.material,
            parameters: [CalculationProcedureParameter(type: ProcedureParameter.minPowderNeeded, value: 5.5)],
          ),
        ],
      );
      double refreshCostOfB(CalculationResult r) => r.overallMaterialCosts
          .singleWhere((a) => a.fileId == 'fb' && a.item == CalculationAttributeItem.powderRefresh)
          .value;
      double expected(double printedGram) => (5.5 - printedGram * 0.45 / 1000) * 30 / 100 / 0.45 * 1000 * 0.08;

      // File b prints 10 cm³ × 0.95 = 9.5 g; legacy C# uses file a's 57 g.
      expect(refreshCostOfB(CostCalculator.calculate(calc)), closeTo(expected(9.5), 1e-9));
      expect(refreshCostOfB(CostCalculator.calculate(calc, legacyCompatible: true)), closeTo(expected(57), 1e-9));
    });

    test('a per-file fee excluded from the margin is excluded with its full cost (C# issue #270)', () {
      final base = _simple(
        rates: const [
          CalculationAttribute(
            attribute: 'HandlingFee',
            type: CalculationAttributeType.handlingFee,
            value: 2,
            applyPerFile: true,
            skipForMargin: true,
          ),
          CalculationAttribute(type: CalculationAttributeType.margin, value: 10, isPercentageValue: true),
        ],
      );
      final info = base.printInfos.single;
      final calc = base.copyWith(printInfos: [info.copyWith(fileUsage: () => info.fileUsage!.copyWith(quantity: 5))]);
      // Material 5 × 0.3125 € + machine 10 h × 1.5 € = 16.5625 €; fee 5 × 2 € = 10 €.
      final fixed = CostCalculator.calculate(calc);
      expect(fixed.getTotalCosts(type: CalculationAttributeType.margin), closeTo(1.65625, 1e-12));
      final legacy = CostCalculator.calculate(calc, legacyCompatible: true);
      expect(legacy.getTotalCosts(type: CalculationAttributeType.margin), closeTo(2.45625, 1e-12));
    });

    test('a procedure addition sums all its parameters (C# issue #271)', () {
      const addition = ProcedureAddition(
        id: 'p',
        parameters: [
          ProcedureCalculationParameter(
            type: ProcedureCalculationType.consumableGoods,
            price: 10,
            quantityInPackage: 2,
          ),
          ProcedureCalculationParameter(
            type: ProcedureCalculationType.consumableGoods,
            price: 4,
            quantityInPackage: 4,
            amountTakenForCalculation: 2,
          ),
          ProcedureCalculationParameter(type: ProcedureCalculationType.machineCosts, price: 1000),
        ],
      );
      expect(addition.calculateCosts(), 7);
      expect(addition.calculateCosts(legacyCompatible: true), 2);
    });

    test('legacy mode over-prices files with several materials like C# (issue #268)', () {
      const pla = Material3d(id: 'pla', name: 'PLA', density: 1.25, unitPrice: 25);
      const petg = Material3d(id: 'petg', name: 'PETG', density: 1.25, unitPrice: 30);
      const calc = Calculation3d(
        id: 'c',
        printInfos: [
          Print3dInfo(
            id: 'i',
            fileUsage: File3dUsage(
              id: 'u',
              file: File3d(id: 'f', fileName: 'part.gcode', volume: 40),
            ),
            materials: [
              Material3dUsage(id: 'a', material: pla, percentageValue: 0.6),
              Material3dUsage(id: 'b', material: petg, percentageValue: 0.4),
            ],
          ),
        ],
      );
      final legacy = CostCalculator.calculate(calc, legacyCompatible: true);
      expect(legacy.getTotalCosts(type: CalculationAttributeType.material), closeTo(2.25, 1e-12));
      expect(
        CostCalculator.calculate(calc).getTotalCosts(type: CalculationAttributeType.material),
        closeTo(1.35, 1e-12),
      );
    });

    test('result serialises to JSON', () {
      final json = CostCalculator.calculate(_simple()).toJson();
      expect(json['totalCosts'], closeTo(3.3125, 1e-12));
      expect((json['printTimes']! as List<Object?>).length, 1);
    });
  });

  group('HourlyMachineRate', () {
    test('computed rate per year', () {
      const rate = HourlyMachineRate(
        id: 'r',
        machineHours: 1000,
        replacementCosts: 1000,
        usefulLifeYears: 4,
        interestRate: 4,
        maintenanceCosts: 50,
      );
      // (250 depreciation + 20 interest + 50 maintenance) / 1000 h
      expect(rate.machineHourRate, closeTo(0.32, 1e-12));
    });

    test('a fixed rate wins, zero machine hours give zero', () {
      expect(const HourlyMachineRate(id: 'r', fixMachineHourRate: 2).machineHourRate, 2);
      expect(const HourlyMachineRate(id: 'r', machineHours: 0).machineHourRate, 0);
    });
  });

  group('models', () {
    test('Calculation3d survives a JSON round trip', () {
      final c = _simple(rates: const [CalculationAttribute(type: CalculationAttributeType.margin, value: 10)]);
      final copy = Calculation3d.fromJson(c.toJson());
      expect(copy.toJson(), c.toJson());
      expect(CostCalculator.calculate(copy).totalCosts, CostCalculator.calculate(c).totalCosts);
    });

    test('printer name and volume', () {
      const p = Printer3d(
        id: 'p',
        model: 'MK4',
        manufacturer: Manufacturer(id: 'm', name: 'Prusa'),
        width: 1.005,
        depth: 1,
        height: 1,
      );
      expect(p.name, 'Prusa, MK4');
      expect(const Printer3d(id: 'p', model: 'Voron').name, 'Voron');
      expect(p.volume, 1.0);
    });

    test('roundHalfEven rounds midpoints to even like C# Math.Round', () {
      expect(roundHalfEven(2.5, 0), 2);
      expect(roundHalfEven(3.5, 0), 4);
      expect(roundHalfEven(1.234, 2), 1.23);
    });
  });
}

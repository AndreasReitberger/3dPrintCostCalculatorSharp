// #306: calculation profiles and how they are applied to a calculation.
import 'dart:convert';

import 'package:print3d_core/print3d_core.dart';
import 'package:test/test.dart';

const _setup = WorkstepUsage(
  id: 'w1',
  workstep: Workstep(id: 'ws1', name: 'Setup', price: 10, calculationType: CalculationType.perJob),
  usageParameter: WorkstepUsageParameter(value: 1),
);

const _filament = Calculation3dProfile(
  id: 'p1',
  name: 'FDM',
  failRate: 5,
  applyTaxRate: true,
  taxRate: 19,
  marginRate: 30,
  handlingsFee: 2,
  applyEnergyCost: true,
  powerLevel: 50,
  energyCostsPerkWh: 0.3,
  applyProcedureSpecificAdditions: true,
  applyNozzleWearCosts: true,
  nozzleReplacementCosts: 20,
  nozzleWearFactorPerPrintJob: 1,
  applyPrintSheetWearCosts: true,
  printSheetReplacementCosts: 40,
  printSheetWearFactorPerPrintJob: 0.5,
  applyMultiMaterialCosts: true,
  multiMaterialChangeCosts: 0.05,
  multiMaterialChangesPerPrint: 10,
  worksteps: [_setup],
);

const _resin = Calculation3dProfile(
  id: 'p2',
  applyProcedureSpecificAdditions: true,
  applyResinGlovesCosts: true,
  glovesPerPrintJob: 2,
  glovesInPackage: 100,
  glovesPackagePrice: 10,
  // Only filters set: in MAUI the filter costs depended on the glove price.
  applyResinFilterCosts: true,
  filtersPerPrintJob: 1,
  filtersInPackage: 10,
  filtersPackagePrice: 5,
  applyResinWashingCosts: true,
  isopropanolContainerContent: 5,
  isopropanolContainerPrice: 25,
  isopropanolPerPrintJob: 0.2,
  applyResinCuringCosts: true,
  curingCostsPerHour: 0.6,
  curingDurationInMintues: 10,
  applyResinTankWearCosts: true,
  resinTankReplacementCosts: 30,
  resinTankWearFactorPerPrintJob: 2,
);

Calculation3d _calculation(Material3dFamily family, {int quantity = 1}) => Calculation3d(
  id: 'c1',
  printInfos: [
    Print3dInfo(
      id: 'i1',
      printer: Printer3d(
        id: 'pr1',
        model: 'Printer',
        materialType: family,
        hourlyMachineRate: const HourlyMachineRate(id: 'r1', fixMachineHourRate: 1),
      ),
      materials: const [
        Material3dUsage(
          id: 'mu1',
          material: Material3d(id: 'm1', name: 'Material', unitPrice: 0),
        ),
      ],
      fileUsage: File3dUsage(
        id: 'u1',
        file: const File3d(id: 'f1', fileName: 'part', printTime: 2),
        quantity: quantity,
      ),
    ),
  ],
);

double _procedureCosts(CalculationResult r) =>
    r.getTotalCosts(type: CalculationAttributeType.procedureSpecificAddition);

void main() {
  test('JSON round trip keeps every field', () {
    final json = jsonDecode(jsonEncode(_filament.toJson())) as Map<String, Object?>;
    final back = Calculation3dProfile.fromJson(json);
    expect(back.toJson(), _filament.toJson());
    final resin = Calculation3dProfile.fromJson(jsonDecode(jsonEncode(_resin.toJson())) as Map<String, Object?>);
    expect(resin.toJson(), _resin.toJson());
  });

  test('reads the PascalCase JSON of the C# library', () {
    final profile = Calculation3dProfile.fromJson({
      'Id': 'p3',
      'Name': 'SLS',
      'FailRate': 3.0,
      'ApplyTaxRate': true,
      'TaxRate': 19.0,
      'HandlingsFee': 1.5,
      'ApplySLSRefreshing': true,
      'PowderInBuildArea': 120.0,
      'CuringDurationInMintues': 15.0,
      'Worksteps': [
        {
          'Id': 'w9',
          'Workstep': {'Id': 'ws9', 'Name': 'Unpack', 'Price': 4.0},
        },
      ],
    });
    expect(profile.id, 'p3');
    expect(profile.name, 'SLS');
    expect(profile.failRate, 3);
    expect(profile.applyTaxRate, isTrue);
    expect(profile.handlingsFee, 1.5);
    expect(profile.applySLSRefreshing, isTrue);
    expect(profile.powderInBuildArea, 120);
    expect(profile.curingDurationInMintues, 15);
    expect(profile.worksteps.single.workstep?.name, 'Unpack');
    expect(profile.worksteps.single.workstep?.price, 4);
  });

  test('derived costs per print job', () {
    expect(_filament.nozzleWearCostsPerPrintJob, closeTo(0.2, 1e-12));
    expect(_filament.printSheetWearCostsPerPrintJob, closeTo(0.2, 1e-12));
    expect(_filament.multiMaterialCostsPerPrintJob, closeTo(0.5, 1e-12));
    expect(_resin.costPerGlove, closeTo(0.1, 1e-12));
    expect(_resin.costPerFilter, closeTo(0.5, 1e-12));
    expect(_resin.costPerLiterIsopropanol, closeTo(5, 1e-12));
    expect(_resin.curingCostsPerPrintJob, closeTo(0.1, 1e-12));
    expect(_resin.resinTankWearCostsPerPrintJob, closeTo(0.6, 1e-12));
    expect(const Calculation3dProfile(id: 'x').costPerGlove, 0);
  });

  test('applyProfile sets rates, energy and worksteps', () {
    final base = _calculation(Material3dFamily.filament).copyWith(
      rates: const [CalculationAttribute(attribute: 'Other', type: CalculationAttributeType.fixCost, value: 1)],
      workstepUsages: const [_setup],
    );
    final c = applyProfile(base, _filament);
    expect(c.failRate, 5);
    expect(c.applyEnergyCost, isTrue);
    expect(c.powerLevel, 50);
    expect(c.energyCostsPerkWh, 0.3);
    expect(c.rates.map((r) => r.attribute), ['Other', 'Tax', 'Margin', 'HandlingFee']);
    final tax = c.rates.firstWhere((r) => r.type == CalculationAttributeType.tax);
    expect(tax.value, 19);
    expect(tax.skipForCalculation, isFalse);
    // The workstep the calculation already has is not added twice.
    expect(c.workstepUsages, hasLength(1));
    expect(c.printInfos, base.printInfos);

    // Applying twice gives the same rates.
    expect(applyProfile(c, _filament).rates, hasLength(4));
  });

  test('tax is skipped when the profile does not apply it', () {
    final c = applyProfile(_calculation(Material3dFamily.filament), _filament.copyWith(applyTaxRate: false));
    expect(c.rates.firstWhere((r) => r.type == CalculationAttributeType.tax).skipForCalculation, isTrue);
  });

  test('filament costs are added per file and piece', () {
    final c = applyProfile(_calculation(Material3dFamily.filament, quantity: 3), _filament);
    expect(c.procedureAttributes.map((a) => a.attribute), [
      ProcedureAttribute.nozzleWear,
      ProcedureAttribute.printSheetWear,
      ProcedureAttribute.multiMaterial,
    ]);
    final r = CostCalculator.calculate(c);
    // (0.2 + 0.2 + 0.5) × 3 pieces
    expect(_procedureCosts(r), closeTo(2.7, 1e-9));
  });

  test('resin costs are added once per job', () {
    final c = applyProfile(_calculation(Material3dFamily.resin, quantity: 3), _resin);
    expect(c.procedureAttributes.map((a) => a.attribute), [
      ProcedureAttribute.glovesCosts,
      ProcedureAttribute.washingCosts,
      ProcedureAttribute.curingCosts,
      ProcedureAttribute.filterCosts,
      ProcedureAttribute.resinTankWear,
    ]);
    final r = CostCalculator.calculate(c);
    // gloves 0.2 + washing 1 + curing 0.1 + filter 0.5 + tank 0.6
    expect(_procedureCosts(r), closeTo(2.4, 1e-9));
  });

  test('costs of another procedure are ignored', () {
    final r = CostCalculator.calculate(applyProfile(_calculation(Material3dFamily.filament), _resin));
    expect(_procedureCosts(r), 0);
  });

  test('nothing is added while procedure specific additions are off', () {
    final c = applyProfile(
      _calculation(Material3dFamily.filament),
      _filament.copyWith(applyProcedureSpecificAdditions: false),
    );
    expect(c.applyProcedureSpecificAdditions, isFalse);
    expect(c.procedureAttributes, isEmpty);
    expect(_procedureCosts(CostCalculator.calculate(c)), 0);
  });

  test('incomplete costs are left out', () {
    const profile = Calculation3dProfile(
      id: 'p4',
      applyProcedureSpecificAdditions: true,
      applyNozzleWearCosts: true,
      nozzleWearFactorPerPrintJob: 1,
      applyResinGlovesCosts: true,
      glovesPerPrintJob: 2,
      applySLSRefreshing: true,
    );
    expect(profileProcedureAttributes(profile), isEmpty);
  });

  test('powder refreshing is a material level attribute', () {
    final attributes = profileProcedureAttributes(
      const Calculation3dProfile(id: 'p5', applySLSRefreshing: true, powderInBuildArea: 80),
    );
    final a = attributes.single;
    expect(a.family, Material3dFamily.powder);
    expect(a.attribute, ProcedureAttribute.materialRefreshingRatio);
    expect(a.level, CalculationLevel.material);
    expect(a.parameters.single.type, ProcedureParameter.minPowderNeeded);
    expect(a.parameters.single.value, 80);
  });
}

import 'package:print3d_core/print3d_core.dart';

import 'legacy_json.dart';

/// Maps the objects of the Xamarin app (`3dPrintCalculatorLibrary` 1.2.3)
/// to `print3d_core`. Each function throws [FormatException] only for
/// input that is not an object at all; odd values fall back to defaults.
abstract final class LegacyModels {
  static Manufacturer manufacturer(LegacyJson j) => Manufacturer(
    id: j.id('Id') ?? derivedId(['manufacturer', j.str('Name')]),
    name: j.str('Name'),
    debitorNumber: j.str('DebitorNumber'),
    isActive: j.flag('IsActive', true),
    website: j.str('Website'),
    note: j.str('Note'),
    countryCode: j.str('CountryCode'),
  );

  static HourlyMachineRate machineRate(LegacyJson j) => HourlyMachineRate(
    id: j.id('Id') ?? derivedId(['rate', j.str('Name')]),
    name: j.str('Name'),
    perYear: j.flag('PerYear', true),
    machineHours: j.dbl('MachineHours'),
    replacementCosts: j.dbl('ReplacementCosts'),
    usefulLifeYears: j.integer('UsefulLifeYears', 4),
    interestRate: j.dbl('InterestRate', 3),
    maintenanceCosts: j.dbl('MaintenanceCosts'),
    locationCosts: j.dbl('LocationCosts'),
    energyCosts: j.dbl('EnergyCosts'),
    additionalCosts: j.dbl('AdditionalCosts'),
    maintenanceCostsVariable: j.dbl('MaintenanceCostsVariable'),
    energyCostsVariable: j.dbl('EnergyCostsVariable'),
    additionalCostsVariable: j.dbl('AdditionalCostsVariable'),
    fixMachineHourRate: j.dbl('FixMachineHourRate', -1),
  );

  /// The build volume of a legacy printer in mm (width, depth, height).
  ///
  /// The Xamarin app stores it in cm, with `1 × 1 × 1` as default for a
  /// printer whose build volume was never entered: that one, and missing
  /// values, come back as `0 × 0 × 0` ("not set").
  static (double, double, double) buildVolume(LegacyJson j) {
    final cm = [j.dbl('Width', 1), j.dbl('Depth', 1), j.dbl('Height', 1)];
    if (cm.every((v) => v == 1 || v <= 0)) return (0, 0, 0);
    double mm(double v) => v <= 0 ? 0 : roundHalfEven(v * 10, 2);
    return (mm(cm[0]), mm(cm[1]), mm(cm[2]));
  }

  /// A printer with its manufacturer and machine rate. Both are embedded in
  /// the legacy JSON; [rates] resolves a rate given only by id.
  static Printer3d printer(LegacyJson j, {Map<String, HourlyMachineRate> rates = const {}}) {
    final manufacturer = j.object('Manufacturer');
    final rate = j.object('HourlyMachineRate');
    final (width, depth, height) = buildVolume(j);
    return Printer3d(
      id: j.id('Id') ?? derivedId(['printer', j.str('Model')]),
      model: j.str('Model'),
      type: j.enumOf('Type', Printer3dType.values, Printer3dType.fdm),
      manufacturer: manufacturer == null ? null : LegacyModels.manufacturer(manufacturer),
      price: j.dbl('Price'),
      tax: j.dbl('Tax'),
      priceIncludesTax: j.flag('PriceIncludesTax', true),
      uri: j.str('Uri'),
      materialType: j.enumOf('MaterialType', Material3dFamily.values, Material3dFamily.filament),
      powerConsumption: j.dbl('PowerConsumption'),
      width: width,
      depth: depth,
      height: height,
      hourlyMachineRate: rate != null ? machineRate(rate) : rates[j.id('HourlyMachineRateId')],
      note: j.str('Note'),
    );
  }

  static Material3d material(LegacyJson j) {
    final manufacturer = j.object('Manufacturer');
    final family = j.enumOf('MaterialFamily', Material3dFamily.values, Material3dFamily.filament);
    return Material3d(
      id: j.id('Id') ?? derivedId(['material', j.str('Name')]),
      name: j.str('Name'),
      sku: j.str('SKU'),
      unit: j.enumOf('Unit', Unit3d.values, Unit3d.kilogram),
      packageSize: j.dbl('PackageSize', 1),
      density: j.dbl('Density', 1),
      factorLToKg: j.dbl('FactorLToKg', 1),
      procedureAttributes: [
        for (final (i, a) in j.objects('ProcedureAttributes').indexed)
          Material3dProcedureAttribute(
            id: a.id('Id') ?? derivedId(['material-attribute', j.str('Id'), '$i']),
            family: a.enumOf('Family', Material3dFamily.values, family),
            attribute: a.enumOf('Attribute', ProcedureAttribute.values, ProcedureAttribute.custom),
            value: a.dbl('Value'),
          ),
      ],
      manufacturer: manufacturer == null ? null : LegacyModels.manufacturer(manufacturer),
      materialFamily: family,
      unitPrice: j.dbl('UnitPrice'),
      tax: j.dbl('Tax'),
      priceIncludesTax: j.flag('PriceIncludesTax', true),
      uri: j.str('Uri'),
      colorCode: j.str('ColorCode'),
      note: j.str('Note'),
      safetyDatasheet: j.str('SafetyDatasheet'),
      technicalDatasheet: j.str('TechnicalDatasheet'),
      spoolWeightUnit: j.enumOf('SpoolWeightUnit', Unit3d.values, Unit3d.gram),
      spoolWeight: j.dbl('SpoolWeight', 200),
    );
  }

  static Workstep workstep(LegacyJson j) => Workstep(
    id: j.id('Id') ?? derivedId(['workstep', j.str('Name')]),
    name: j.str('Name'),
    price: j.dbl('Price'),
    calculationType: j.enumOf('CalculationType', CalculationType.values, CalculationType.perHour),
    type: j.enumOf('Type', WorkstepType.values, WorkstepType.pre),
    note: j.str('Note'),
  );

  /// Customers were already written by the C# library; `print3d_core` reads
  /// their PascalCase JSON.
  static Customer3d customer(LegacyJson j) => Customer3d.fromJson(j);

  /// The usage of a work step: `UsageParameter` of newer versions, else the
  /// `Duration` (per hour) or `Quantity` of the work step itself.
  static WorkstepUsage workstepUsage(LegacyJson j, String calculationId, int index) {
    final ws = j.object('Workstep') ?? j;
    final step = workstep(ws);
    final p = j.object('UsageParameter');
    final WorkstepUsageParameter parameter;
    if (p != null) {
      parameter = WorkstepUsageParameter(
        parameterType: p.enumOf(
          'ParameterType',
          WorkstepUsageParameterType.values,
          WorkstepUsageParameterType.quantity,
        ),
        value: p.dbl('Value'),
      );
    } else if (step.calculationType == CalculationType.perHour) {
      parameter = WorkstepUsageParameter(
        parameterType: WorkstepUsageParameterType.duration,
        value: ws.dbl('Duration', j.dbl('Duration')),
      );
    } else {
      parameter = WorkstepUsageParameter(value: ws.dbl('Quantity', j.dbl('Quantity', 1)));
    }
    return WorkstepUsage(
      id: j == ws
          ? derivedId(['workstep-usage', calculationId, '$index'])
          : j.id('Id') ?? derivedId(['workstep-usage', calculationId, '$index']),
      workstep: step,
      usageParameter: parameter,
    );
  }

  /// The selected object: by [id], else the [embedded] one (also when it is
  /// missing in [all]), else the first.
  static T? _selected<T extends Object>(List<T> all, String? id, LegacyJson? embedded, T Function(LegacyJson) read) {
    String idOf(T o) => switch (o) {
      final Printer3d p => p.id,
      final Material3d m => m.id,
      _ => '',
    };
    final byId = all.where((o) => idOf(o) == id).firstOrNull;
    if (byId != null) return byId;
    if (embedded != null) {
      final e = read(embedded);
      return all.where((o) => idOf(o) == idOf(e)).firstOrNull ?? e;
    }
    return all.firstOrNull;
  }

  static CalculationAttribute attribute(LegacyJson j) => CalculationAttribute(
    attribute: j.str('Attribute'),
    type: j.enumOf('Type', CalculationAttributeType.values, CalculationAttributeType.all),
    item: j.enumOf('Item', CalculationAttributeItem.values, CalculationAttributeItem.defaultItem),
    target: j.enumOf('Target', CalculationAttributeTarget.values, CalculationAttributeTarget.printTime),
    value: j.dbl('Value'),
    fileId: j.id('FileId') ?? emptyId,
    fileName: j.str('FileName'),
    linkedId: j.id('LinkedId') ?? emptyId,
    isPercentageValue: j.flag('IsPercentageValue'),
    applyPerFile: j.flag('ApplyPerFile'),
    skipForCalculation: j.flag('SkipForCalculation'),
    skipForMargin: j.flag('SkipForMargin'),
  );

  static CalculationProcedureAttribute procedureAttribute(LegacyJson j) => CalculationProcedureAttribute(
    family: j.enumOf('Family', Material3dFamily.values, Material3dFamily.filament),
    attribute: j.enumOf('Attribute', ProcedureAttribute.values, ProcedureAttribute.custom),
    parameters: [
      for (final p in j.objects('Parameters'))
        CalculationProcedureParameter(type: _procedureParameter(p['Type']), value: p.dbl('Value')),
    ],
    level: j.enumOf('Level', CalculationLevel.values, CalculationLevel.printer),
    perPiece: j.flag('PerPiece'),
    perFile: j.flag('PerFile'),
  );

  static ProcedureParameter _procedureParameter(Object? value) => switch (value) {
    final int code => ProcedureParameter.values.where((p) => p.value == code).firstOrNull ?? ProcedureParameter.custom,
    final String name =>
      ProcedureParameter.values.where((p) => p.csharpName == name || p.name == name).firstOrNull ??
          ProcedureParameter.custom,
    _ => ProcedureParameter.custom,
  };

  static CustomAddition customAddition(LegacyJson j) => CustomAddition(
    id: j.id('Id') ?? derivedId(['custom-addition', j.str('Name')]),
    name: j.str('Name'),
    percentage: j.dbl('Percentage', 1),
    order: j.integer('Order'),
    calculationType: j.enumOf(
      'CalculationType',
      CustomAdditionCalculationType.values,
      CustomAdditionCalculationType.beforeApplyingMargin,
    ),
  );

  static File3d file(LegacyJson j, String calculationId, int index) {
    final weight = j.object('Weight');
    return File3d(
      id: j.id('Id') ?? derivedId(['file', calculationId, '$index']),
      name: j.str('Name'),
      fileName: j.str('FileName'),
      filePath: j.str('FilePath'),
      volume: j.dbl('Volume'),
      weight: weight == null
          ? File3dWeight.unknown
          : File3dWeight(weight: weight.dbl('Weight', -1), unit: weight.enumOf('Unit', Unit3d.values, Unit3d.gram)),
      printTime: j.dbl('PrintTime'),
    );
  }

  /// An old calculation (files, printers and materials side by side, with
  /// the results stored) as `print3d_core` calculation. Each file becomes a
  /// print info with the selected printer and material: the Xamarin app
  /// calculated every file with them. [warnings] collects what was left out.
  static Calculation3d calculation(LegacyJson j, {List<String>? warnings}) {
    final id = j.id('Id') ?? derivedId(['calculation', j.str('Name'), j.str('Created')]);
    final printers = [for (final p in j.objects('Printers')) printer(p)];
    final materials = [for (final m in j.objects('Materials')) material(m)];
    final selectedPrinter = _selected(printers, j.id('PrinterId'), j.object('Printer'), printer);
    final selectedMaterial = _selected(materials, j.id('MaterialId'), j.object('Material'), material);
    if (printers.length > 1 || materials.length > 1) {
      warnings?.add(
        '${j.str('Name')}: ${printers.length} printers and ${materials.length} materials, '
        'imported with ${selectedPrinter?.model} and ${selectedMaterial?.name}',
      );
    }

    final printInfos = <Print3dInfo>[];
    for (final (i, f) in j.objects('Files').indexed) {
      final file = LegacyModels.file(f, id, i);
      printInfos.add(
        Print3dInfo(
          id: derivedId(['print-info', id, file.id]),
          name: file.name,
          fileUsage: File3dUsage(
            id: derivedId(['file-usage', id, file.id]),
            file: file,
            quantity: f.integer('Quantity', 1),
            multiplyPrintTimeWithQuantity: f.flag('MultiplyPrintTimeWithQuantity', true),
            printTimeQuantityFactor: f.dbl('PrintTimeQuantityFactor', 1),
          ),
          printer: selectedPrinter,
          materials: [
            if (selectedMaterial != null)
              Material3dUsage(id: derivedId(['material-usage', id, file.id]), material: selectedMaterial),
          ],
        ),
      );
    }

    final usages = j.objects('WorkstepUsages');
    final created = DateTime.tryParse(j.str('Created'));
    final customer = j.object('Customer');
    final items = j.objects('AdditionalItems');
    final additions = j.objects('ProcedureAdditions');
    if (items.isNotEmpty) warnings?.add('${j.str('Name')}: ${items.length} additional items left out');
    if (additions.isNotEmpty) warnings?.add('${j.str('Name')}: ${additions.length} procedure additions left out');
    return Calculation3d(
      id: id,
      name: j.str('Name'),
      state: j.enumOf('State', CalculationState.values, CalculationState.draft),
      created: created,
      customerId: j.id('CustomerId') ?? customer?.id('Id'),
      powerLevel: j.dbl('PowerLevel'),
      failRate: j.dbl('FailRate'),
      energyCostsPerkWh: j.dbl('EnergyCostsPerkWh'),
      applyEnergyCost: j.flag('ApplyEnergyCost'),
      rates: [for (final r in j.objects('Rates')) attribute(r)],
      printInfos: printInfos,
      workstepUsages: [
        for (final (i, u) in (usages.isNotEmpty ? usages : j.objects('WorkSteps')).indexed) workstepUsage(u, id, i),
      ],
      customAdditions: [for (final c in j.objects('CustomAdditions')) customAddition(c)],
      applyEnhancedMarginSettings: j.flag('ApplyEnhancedMarginSettings'),
      excludePrinterCostsFromMarginCalculation: j.flag('ExcludePrinterCostsFromMarginCalculation'),
      excludeMaterialCostsFromMarginCalculation: j.flag('ExcludeMaterialCostsFromMarginCalculation'),
      excludeWorkstepsFromMarginCalculation: j.flag('ExcludeWorkstepsFromMarginCalculation'),
      applyProcedureSpecificAdditions: j.flag('ApplyProcedureSpecificAdditions'),
      procedure: j.enumOf('Procedure', Material3dFamily.values, Material3dFamily.misc),
      procedureAttributes: [for (final a in j.objects('ProcedureAttributes')) procedureAttribute(a)],
    );
  }
}

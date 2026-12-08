import 'package:meta/meta.dart';

import '../enums.dart';
import '../json.dart';
import '../models/additions.dart';
import '../models/calculation_attribute.dart';
import '../models/workstep.dart';
import 'calculation.dart';

/// Reusable settings of a calculation: rates, energy, margin options and the
/// procedure specific costs of filament, resin and powder printing.
/// Mirrors `Calculation3dProfile`; the margin options, [handlingFeePerFile]
/// and [applyProcedureSpecificAdditions] are additions of the Dart port.
///
/// Apply it with [applyProfile].
@immutable
class Calculation3dProfile {
  const Calculation3dProfile({
    required this.id,
    this.name = '',
    this.failRate = 0,
    this.applyTaxRate = false,
    this.taxRate = 0,
    this.marginRate = 0,
    this.handlingsFee = 0,
    this.handlingFeePerFile = false,
    this.applyEnergyCost = false,
    this.powerLevel = 0,
    this.energyCostsPerkWh = 0,
    this.applyEnhancedMarginSettings = false,
    this.excludePrinterCostsFromMarginCalculation = false,
    this.excludeMaterialCostsFromMarginCalculation = false,
    this.excludeWorkstepsFromMarginCalculation = false,
    this.applyMarginToProjectCosts = false,
    this.applyProcedureSpecificAdditions = false,
    this.applyNozzleWearCosts = false,
    this.nozzleReplacementCosts = 0,
    this.nozzleWearFactorPerPrintJob = 0,
    this.applyPrintSheetWearCosts = false,
    this.printSheetReplacementCosts = 0,
    this.printSheetWearFactorPerPrintJob = 0,
    this.applyMultiMaterialCosts = false,
    this.multiMaterialChangeCosts = 0,
    this.multiMaterialAllSelectetMaterialsAreUsed = false,
    this.multiMaterialChangesPerPrint = 0,
    this.applyResinGlovesCosts = false,
    this.glovesPerPrintJob = 0,
    this.glovesInPackage = 0,
    this.glovesPackagePrice = 0,
    this.applyResinFilterCosts = false,
    this.filtersPerPrintJob = 0,
    this.filtersInPackage = 0,
    this.filtersPackagePrice = 0,
    this.applyResinWashingCosts = false,
    this.isopropanolContainerContent = 0,
    this.isopropanolContainerPrice = 0,
    this.isopropanolPerPrintJob = 0,
    this.applyResinCuringCosts = false,
    this.curingCostsPerHour = 0,
    this.curingDurationInMintues = 0,
    this.applyResinTankWearCosts = false,
    this.resinTankReplacementCosts = 0,
    this.resinTankWearFactorPerPrintJob = 0,
    this.applySLSRefreshing = false,
    this.powderInBuildArea = 0,
    this.procedureAdditions = const [],
    this.worksteps = const [],
  });

  /// Reads the camelCase JSON of this package and the PascalCase JSON that
  /// the C# library writes.
  factory Calculation3dProfile.fromJson(Json json) {
    final j = _camelCaseDeep(json) as Json;
    double d(String key) => readDouble(j, key);
    bool b(String key) => readBool(j, key);
    return Calculation3dProfile(
      id: readId(j, 'id'),
      name: readString(j, 'name'),
      failRate: d('failRate'),
      applyTaxRate: b('applyTaxRate'),
      taxRate: d('taxRate'),
      marginRate: d('marginRate'),
      handlingsFee: d('handlingsFee'),
      handlingFeePerFile: b('handlingFeePerFile'),
      applyEnergyCost: b('applyEnergyCost'),
      powerLevel: d('powerLevel'),
      energyCostsPerkWh: d('energyCostsPerkWh'),
      applyEnhancedMarginSettings: b('applyEnhancedMarginSettings'),
      excludePrinterCostsFromMarginCalculation: b('excludePrinterCostsFromMarginCalculation'),
      excludeMaterialCostsFromMarginCalculation: b('excludeMaterialCostsFromMarginCalculation'),
      excludeWorkstepsFromMarginCalculation: b('excludeWorkstepsFromMarginCalculation'),
      applyMarginToProjectCosts: b('applyMarginToProjectCosts'),
      applyProcedureSpecificAdditions: b('applyProcedureSpecificAdditions'),
      applyNozzleWearCosts: b('applyNozzleWearCosts'),
      nozzleReplacementCosts: d('nozzleReplacementCosts'),
      nozzleWearFactorPerPrintJob: d('nozzleWearFactorPerPrintJob'),
      applyPrintSheetWearCosts: b('applyPrintSheetWearCosts'),
      printSheetReplacementCosts: d('printSheetReplacementCosts'),
      printSheetWearFactorPerPrintJob: d('printSheetWearFactorPerPrintJob'),
      applyMultiMaterialCosts: b('applyMultiMaterialCosts'),
      multiMaterialChangeCosts: d('multiMaterialChangeCosts'),
      multiMaterialAllSelectetMaterialsAreUsed: b('multiMaterialAllSelectetMaterialsAreUsed'),
      multiMaterialChangesPerPrint: d('multiMaterialChangesPerPrint'),
      applyResinGlovesCosts: b('applyResinGlovesCosts'),
      glovesPerPrintJob: d('glovesPerPrintJob'),
      glovesInPackage: d('glovesInPackage'),
      glovesPackagePrice: d('glovesPackagePrice'),
      applyResinFilterCosts: b('applyResinFilterCosts'),
      filtersPerPrintJob: d('filtersPerPrintJob'),
      filtersInPackage: d('filtersInPackage'),
      filtersPackagePrice: d('filtersPackagePrice'),
      applyResinWashingCosts: b('applyResinWashingCosts'),
      isopropanolContainerContent: d('isopropanolContainerContent'),
      isopropanolContainerPrice: d('isopropanolContainerPrice'),
      isopropanolPerPrintJob: d('isopropanolPerPrintJob'),
      applyResinCuringCosts: b('applyResinCuringCosts'),
      curingCostsPerHour: d('curingCostsPerHour'),
      curingDurationInMintues: d('curingDurationInMintues'),
      applyResinTankWearCosts: b('applyResinTankWearCosts'),
      resinTankReplacementCosts: d('resinTankReplacementCosts'),
      resinTankWearFactorPerPrintJob: d('resinTankWearFactorPerPrintJob'),
      applySLSRefreshing: b('applySLSRefreshing') || b('applySlsRefreshing'),
      powderInBuildArea: d('powderInBuildArea'),
      procedureAdditions: readList(j, 'procedureAdditions', ProcedureAddition.fromJson),
      worksteps: readList(j, 'worksteps', WorkstepUsage.fromJson),
    );
  }

  final String id;
  final String name;

  /// Fail rate in percent.
  final double failRate;
  final bool applyTaxRate;

  /// Tax in percent.
  final double taxRate;

  /// Margin in percent.
  final double marginRate;

  /// Fixed handling fee (C# name `HandlingsFee`).
  final double handlingsFee;
  final bool handlingFeePerFile;
  final bool applyEnergyCost;

  /// Share of the printer's power consumption in percent.
  final double powerLevel;
  final double energyCostsPerkWh;

  final bool applyEnhancedMarginSettings;
  final bool excludePrinterCostsFromMarginCalculation;
  final bool excludeMaterialCostsFromMarginCalculation;
  final bool excludeWorkstepsFromMarginCalculation;
  final bool applyMarginToProjectCosts;

  /// Whether the procedure specific costs below and [procedureAdditions]
  /// are calculated.
  final bool applyProcedureSpecificAdditions;

  // Filament
  final bool applyNozzleWearCosts;
  final double nozzleReplacementCosts;

  /// Wear of the nozzle per print job in percent.
  final double nozzleWearFactorPerPrintJob;
  final bool applyPrintSheetWearCosts;
  final double printSheetReplacementCosts;

  /// Wear of the print sheet per print job in percent.
  final double printSheetWearFactorPerPrintJob;
  final bool applyMultiMaterialCosts;

  /// Costs of one material change.
  final double multiMaterialChangeCosts;

  /// Kept from C#; not used by the calculation.
  final bool multiMaterialAllSelectetMaterialsAreUsed;
  final double multiMaterialChangesPerPrint;

  // Resin
  final bool applyResinGlovesCosts;
  final double glovesPerPrintJob;
  final double glovesInPackage;
  final double glovesPackagePrice;
  final bool applyResinFilterCosts;
  final double filtersPerPrintJob;
  final double filtersInPackage;
  final double filtersPackagePrice;
  final bool applyResinWashingCosts;

  /// Content of an isopropanol container in liters.
  final double isopropanolContainerContent;
  final double isopropanolContainerPrice;

  /// Isopropanol per print job in liters.
  final double isopropanolPerPrintJob;
  final bool applyResinCuringCosts;
  final double curingCostsPerHour;

  /// Curing time in minutes (C# spelling `CuringDurationInMintues`).
  final double curingDurationInMintues;
  final bool applyResinTankWearCosts;
  final double resinTankReplacementCosts;

  /// Wear of the resin tank per print job in percent.
  final double resinTankWearFactorPerPrintJob;

  // Powder
  final bool applySLSRefreshing;

  /// Minimum powder needed in the build area (C# `PowderInBuildArea`).
  final double powderInBuildArea;

  final List<ProcedureAddition> procedureAdditions;

  /// Worksteps added to every calculation with this profile.
  final List<WorkstepUsage> worksteps;

  /// Like C# `NozzleWearCostsPerPrintJob`.
  double get nozzleWearCostsPerPrintJob =>
      nozzleReplacementCosts > 0 ? nozzleReplacementCosts * (nozzleWearFactorPerPrintJob / 100) : 0;

  /// Like C# `PrintSheetWearCostsPerPrintJob`.
  double get printSheetWearCostsPerPrintJob =>
      printSheetReplacementCosts > 0 ? printSheetReplacementCosts * (printSheetWearFactorPerPrintJob / 100) : 0;

  /// Like C# `ResinTankWearCostsPerPrintJob`.
  double get resinTankWearCostsPerPrintJob =>
      resinTankReplacementCosts > 0 ? resinTankReplacementCosts * (resinTankWearFactorPerPrintJob / 100) : 0;

  double get costPerGlove => glovesInPackage > 0 ? glovesPackagePrice / glovesInPackage : 0;

  double get costPerFilter => filtersInPackage > 0 ? filtersPackagePrice / filtersInPackage : 0;

  double get costPerLiterIsopropanol =>
      isopropanolContainerContent > 0 ? isopropanolContainerPrice / isopropanolContainerContent : 0;

  double get curingCostsPerPrintJob => curingCostsPerHour * curingDurationInMintues / 60;

  double get multiMaterialCostsPerPrintJob => multiMaterialChangeCosts * multiMaterialChangesPerPrint;

  Calculation3dProfile copyWith({
    String? name,
    double? failRate,
    bool? applyTaxRate,
    double? taxRate,
    double? marginRate,
    double? handlingsFee,
    bool? handlingFeePerFile,
    bool? applyEnergyCost,
    double? powerLevel,
    double? energyCostsPerkWh,
    bool? applyEnhancedMarginSettings,
    bool? excludePrinterCostsFromMarginCalculation,
    bool? excludeMaterialCostsFromMarginCalculation,
    bool? excludeWorkstepsFromMarginCalculation,
    bool? applyMarginToProjectCosts,
    bool? applyProcedureSpecificAdditions,
    bool? applyNozzleWearCosts,
    double? nozzleReplacementCosts,
    double? nozzleWearFactorPerPrintJob,
    bool? applyPrintSheetWearCosts,
    double? printSheetReplacementCosts,
    double? printSheetWearFactorPerPrintJob,
    bool? applyMultiMaterialCosts,
    double? multiMaterialChangeCosts,
    bool? multiMaterialAllSelectetMaterialsAreUsed,
    double? multiMaterialChangesPerPrint,
    bool? applyResinGlovesCosts,
    double? glovesPerPrintJob,
    double? glovesInPackage,
    double? glovesPackagePrice,
    bool? applyResinFilterCosts,
    double? filtersPerPrintJob,
    double? filtersInPackage,
    double? filtersPackagePrice,
    bool? applyResinWashingCosts,
    double? isopropanolContainerContent,
    double? isopropanolContainerPrice,
    double? isopropanolPerPrintJob,
    bool? applyResinCuringCosts,
    double? curingCostsPerHour,
    double? curingDurationInMintues,
    bool? applyResinTankWearCosts,
    double? resinTankReplacementCosts,
    double? resinTankWearFactorPerPrintJob,
    bool? applySLSRefreshing,
    double? powderInBuildArea,
    List<ProcedureAddition>? procedureAdditions,
    List<WorkstepUsage>? worksteps,
  }) => Calculation3dProfile(
    id: id,
    name: name ?? this.name,
    failRate: failRate ?? this.failRate,
    applyTaxRate: applyTaxRate ?? this.applyTaxRate,
    taxRate: taxRate ?? this.taxRate,
    marginRate: marginRate ?? this.marginRate,
    handlingsFee: handlingsFee ?? this.handlingsFee,
    handlingFeePerFile: handlingFeePerFile ?? this.handlingFeePerFile,
    applyEnergyCost: applyEnergyCost ?? this.applyEnergyCost,
    powerLevel: powerLevel ?? this.powerLevel,
    energyCostsPerkWh: energyCostsPerkWh ?? this.energyCostsPerkWh,
    applyEnhancedMarginSettings: applyEnhancedMarginSettings ?? this.applyEnhancedMarginSettings,
    excludePrinterCostsFromMarginCalculation:
        excludePrinterCostsFromMarginCalculation ?? this.excludePrinterCostsFromMarginCalculation,
    excludeMaterialCostsFromMarginCalculation:
        excludeMaterialCostsFromMarginCalculation ?? this.excludeMaterialCostsFromMarginCalculation,
    excludeWorkstepsFromMarginCalculation:
        excludeWorkstepsFromMarginCalculation ?? this.excludeWorkstepsFromMarginCalculation,
    applyMarginToProjectCosts: applyMarginToProjectCosts ?? this.applyMarginToProjectCosts,
    applyProcedureSpecificAdditions: applyProcedureSpecificAdditions ?? this.applyProcedureSpecificAdditions,
    applyNozzleWearCosts: applyNozzleWearCosts ?? this.applyNozzleWearCosts,
    nozzleReplacementCosts: nozzleReplacementCosts ?? this.nozzleReplacementCosts,
    nozzleWearFactorPerPrintJob: nozzleWearFactorPerPrintJob ?? this.nozzleWearFactorPerPrintJob,
    applyPrintSheetWearCosts: applyPrintSheetWearCosts ?? this.applyPrintSheetWearCosts,
    printSheetReplacementCosts: printSheetReplacementCosts ?? this.printSheetReplacementCosts,
    printSheetWearFactorPerPrintJob: printSheetWearFactorPerPrintJob ?? this.printSheetWearFactorPerPrintJob,
    applyMultiMaterialCosts: applyMultiMaterialCosts ?? this.applyMultiMaterialCosts,
    multiMaterialChangeCosts: multiMaterialChangeCosts ?? this.multiMaterialChangeCosts,
    multiMaterialAllSelectetMaterialsAreUsed:
        multiMaterialAllSelectetMaterialsAreUsed ?? this.multiMaterialAllSelectetMaterialsAreUsed,
    multiMaterialChangesPerPrint: multiMaterialChangesPerPrint ?? this.multiMaterialChangesPerPrint,
    applyResinGlovesCosts: applyResinGlovesCosts ?? this.applyResinGlovesCosts,
    glovesPerPrintJob: glovesPerPrintJob ?? this.glovesPerPrintJob,
    glovesInPackage: glovesInPackage ?? this.glovesInPackage,
    glovesPackagePrice: glovesPackagePrice ?? this.glovesPackagePrice,
    applyResinFilterCosts: applyResinFilterCosts ?? this.applyResinFilterCosts,
    filtersPerPrintJob: filtersPerPrintJob ?? this.filtersPerPrintJob,
    filtersInPackage: filtersInPackage ?? this.filtersInPackage,
    filtersPackagePrice: filtersPackagePrice ?? this.filtersPackagePrice,
    applyResinWashingCosts: applyResinWashingCosts ?? this.applyResinWashingCosts,
    isopropanolContainerContent: isopropanolContainerContent ?? this.isopropanolContainerContent,
    isopropanolContainerPrice: isopropanolContainerPrice ?? this.isopropanolContainerPrice,
    isopropanolPerPrintJob: isopropanolPerPrintJob ?? this.isopropanolPerPrintJob,
    applyResinCuringCosts: applyResinCuringCosts ?? this.applyResinCuringCosts,
    curingCostsPerHour: curingCostsPerHour ?? this.curingCostsPerHour,
    curingDurationInMintues: curingDurationInMintues ?? this.curingDurationInMintues,
    applyResinTankWearCosts: applyResinTankWearCosts ?? this.applyResinTankWearCosts,
    resinTankReplacementCosts: resinTankReplacementCosts ?? this.resinTankReplacementCosts,
    resinTankWearFactorPerPrintJob: resinTankWearFactorPerPrintJob ?? this.resinTankWearFactorPerPrintJob,
    applySLSRefreshing: applySLSRefreshing ?? this.applySLSRefreshing,
    powderInBuildArea: powderInBuildArea ?? this.powderInBuildArea,
    procedureAdditions: procedureAdditions ?? this.procedureAdditions,
    worksteps: worksteps ?? this.worksteps,
  );

  Json toJson() => {
    'id': id,
    'name': name,
    'failRate': failRate,
    'applyTaxRate': applyTaxRate,
    'taxRate': taxRate,
    'marginRate': marginRate,
    'handlingsFee': handlingsFee,
    'handlingFeePerFile': handlingFeePerFile,
    'applyEnergyCost': applyEnergyCost,
    'powerLevel': powerLevel,
    'energyCostsPerkWh': energyCostsPerkWh,
    'applyEnhancedMarginSettings': applyEnhancedMarginSettings,
    'excludePrinterCostsFromMarginCalculation': excludePrinterCostsFromMarginCalculation,
    'excludeMaterialCostsFromMarginCalculation': excludeMaterialCostsFromMarginCalculation,
    'excludeWorkstepsFromMarginCalculation': excludeWorkstepsFromMarginCalculation,
    'applyMarginToProjectCosts': applyMarginToProjectCosts,
    'applyProcedureSpecificAdditions': applyProcedureSpecificAdditions,
    'applyNozzleWearCosts': applyNozzleWearCosts,
    'nozzleReplacementCosts': nozzleReplacementCosts,
    'nozzleWearFactorPerPrintJob': nozzleWearFactorPerPrintJob,
    'applyPrintSheetWearCosts': applyPrintSheetWearCosts,
    'printSheetReplacementCosts': printSheetReplacementCosts,
    'printSheetWearFactorPerPrintJob': printSheetWearFactorPerPrintJob,
    'applyMultiMaterialCosts': applyMultiMaterialCosts,
    'multiMaterialChangeCosts': multiMaterialChangeCosts,
    'multiMaterialAllSelectetMaterialsAreUsed': multiMaterialAllSelectetMaterialsAreUsed,
    'multiMaterialChangesPerPrint': multiMaterialChangesPerPrint,
    'applyResinGlovesCosts': applyResinGlovesCosts,
    'glovesPerPrintJob': glovesPerPrintJob,
    'glovesInPackage': glovesInPackage,
    'glovesPackagePrice': glovesPackagePrice,
    'applyResinFilterCosts': applyResinFilterCosts,
    'filtersPerPrintJob': filtersPerPrintJob,
    'filtersInPackage': filtersInPackage,
    'filtersPackagePrice': filtersPackagePrice,
    'applyResinWashingCosts': applyResinWashingCosts,
    'isopropanolContainerContent': isopropanolContainerContent,
    'isopropanolContainerPrice': isopropanolContainerPrice,
    'isopropanolPerPrintJob': isopropanolPerPrintJob,
    'applyResinCuringCosts': applyResinCuringCosts,
    'curingCostsPerHour': curingCostsPerHour,
    'curingDurationInMintues': curingDurationInMintues,
    'applyResinTankWearCosts': applyResinTankWearCosts,
    'resinTankReplacementCosts': resinTankReplacementCosts,
    'resinTankWearFactorPerPrintJob': resinTankWearFactorPerPrintJob,
    'applySLSRefreshing': applySLSRefreshing,
    'powderInBuildArea': powderInBuildArea,
    'procedureAdditions': [for (final a in procedureAdditions) a.toJson()],
    'worksteps': [for (final w in worksteps) w.toJson()],
  };

  @override
  bool operator ==(Object other) => other is Calculation3dProfile && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// [camelCaseKeys] for nested maps and lists, so worksteps and procedure
/// additions written by C# are read as well.
Object? _camelCaseDeep(Object? value) => switch (value) {
  final Map<String, Object?> map => camelCaseKeys({for (final e in map.entries) e.key: _camelCaseDeep(e.value)}),
  final List<Object?> list => [for (final e in list) _camelCaseDeep(e)],
  _ => value,
};

/// The procedure attributes that [profile] adds to a calculation, built
/// like the MAUI app (`CalculatorPageViewModel`). Costs that are switched
/// on but incomplete (e.g. no replacement costs) are left out.
List<CalculationProcedureAttribute> profileProcedureAttributes(Calculation3dProfile profile) {
  final p = profile;
  CalculationProcedureAttribute attribute(
    Material3dFamily family,
    ProcedureAttribute attribute,
    ProcedureParameter type,
    double value, {
    CalculationLevel level = CalculationLevel.printer,
    bool perJobOnly = false,
  }) => CalculationProcedureAttribute(
    family: family,
    attribute: attribute,
    parameters: [CalculationProcedureParameter(type: type, value: value)],
    level: level,
    perFile: !perJobOnly,
    perPiece: !perJobOnly,
  );

  const filament = Material3dFamily.filament;
  const resin = Material3dFamily.resin;
  return [
    // Filament
    if (p.applyNozzleWearCosts && p.nozzleWearFactorPerPrintJob > 0 && p.nozzleReplacementCosts > 0)
      attribute(
        filament,
        ProcedureAttribute.nozzleWear,
        ProcedureParameter.nozzleWearCosts,
        p.nozzleWearCostsPerPrintJob,
      ),
    if (p.applyPrintSheetWearCosts && p.printSheetWearFactorPerPrintJob > 0 && p.printSheetReplacementCosts > 0)
      attribute(
        filament,
        ProcedureAttribute.printSheetWear,
        ProcedureParameter.printSheetWearCosts,
        p.printSheetWearCostsPerPrintJob,
      ),
    if (p.applyMultiMaterialCosts && p.multiMaterialChangeCosts > 0 && p.multiMaterialChangesPerPrint > 0)
      attribute(
        filament,
        ProcedureAttribute.multiMaterial,
        ProcedureParameter.multiMaterialChangeCosts,
        p.multiMaterialCostsPerPrintJob,
      ),
    // Resin, once per print job
    if (p.applyResinGlovesCosts && p.costPerGlove > 0 && p.glovesPerPrintJob > 0)
      attribute(
        resin,
        ProcedureAttribute.glovesCosts,
        ProcedureParameter.gloveCosts,
        p.glovesPerPrintJob * p.costPerGlove,
        perJobOnly: true,
      ),
    if (p.applyResinWashingCosts && p.costPerLiterIsopropanol > 0 && p.isopropanolPerPrintJob > 0)
      attribute(
        resin,
        ProcedureAttribute.washingCosts,
        ProcedureParameter.washingCosts,
        p.costPerLiterIsopropanol * p.isopropanolPerPrintJob,
        perJobOnly: true,
      ),
    if (p.applyResinCuringCosts && p.curingCostsPerPrintJob > 0)
      attribute(
        resin,
        ProcedureAttribute.curingCosts,
        ProcedureParameter.curingCosts,
        p.curingCostsPerPrintJob,
        perJobOnly: true,
      ),
    if (p.applyResinFilterCosts && p.costPerFilter > 0 && p.filtersPerPrintJob > 0)
      attribute(
        resin,
        ProcedureAttribute.filterCosts,
        ProcedureParameter.filterCosts,
        p.costPerFilter * p.filtersPerPrintJob,
        perJobOnly: true,
      ),
    if (p.applyResinTankWearCosts && p.resinTankWearFactorPerPrintJob > 0 && p.resinTankReplacementCosts > 0)
      attribute(
        resin,
        ProcedureAttribute.resinTankWear,
        ProcedureParameter.resinTankWearCosts,
        p.resinTankWearCostsPerPrintJob,
        perJobOnly: true,
      ),
    // Powder
    if (p.applySLSRefreshing && p.powderInBuildArea > 0)
      attribute(
        Material3dFamily.powder,
        ProcedureAttribute.materialRefreshingRatio,
        ProcedureParameter.minPowderNeeded,
        p.powderInBuildArea,
        level: CalculationLevel.material,
      ),
  ];
}

/// [calculation] with the settings of [profile]: rates (Tax, Margin and
/// HandlingFee as the apps set them; other rates are kept), fail rate, energy, margin options,
/// procedure attributes and additions. The profile's worksteps are added
/// unless the calculation has a usage with the same id already. Print
/// files, items and custom additions stay as they are.
Calculation3d applyProfile(Calculation3d calculation, Calculation3dProfile profile) {
  final p = profile;
  final workstepIds = {for (final w in calculation.workstepUsages) w.id};
  return calculation.copyWith(
    failRate: p.failRate,
    applyEnergyCost: p.applyEnergyCost,
    powerLevel: p.powerLevel,
    energyCostsPerkWh: p.energyCostsPerkWh,
    rates: [
      for (final r in calculation.rates)
        if (r.type != CalculationAttributeType.tax &&
            r.type != CalculationAttributeType.margin &&
            r.type != CalculationAttributeType.handlingFee &&
            r.attribute != 'HandlingFee')
          r,
      CalculationAttribute(
        attribute: 'Tax',
        type: CalculationAttributeType.tax,
        value: p.taxRate,
        isPercentageValue: true,
        skipForCalculation: !p.applyTaxRate,
      ),
      CalculationAttribute(
        attribute: 'Margin',
        type: CalculationAttributeType.margin,
        value: p.marginRate,
        isPercentageValue: true,
      ),
      CalculationAttribute(
        attribute: 'HandlingFee',
        type: CalculationAttributeType.fixCost,
        value: p.handlingsFee,
        applyPerFile: p.handlingFeePerFile,
      ),
    ],
    applyEnhancedMarginSettings: p.applyEnhancedMarginSettings,
    excludePrinterCostsFromMarginCalculation: p.excludePrinterCostsFromMarginCalculation,
    excludeMaterialCostsFromMarginCalculation: p.excludeMaterialCostsFromMarginCalculation,
    excludeWorkstepsFromMarginCalculation: p.excludeWorkstepsFromMarginCalculation,
    applyMarginToProjectCosts: p.applyMarginToProjectCosts,
    applyProcedureSpecificAdditions: p.applyProcedureSpecificAdditions,
    procedureAttributes: p.applyProcedureSpecificAdditions ? profileProcedureAttributes(p) : const [],
    procedureAdditions: p.applyProcedureSpecificAdditions ? p.procedureAdditions : const [],
    workstepUsages: [
      ...calculation.workstepUsages,
      for (final w in p.worksteps)
        if (!workstepIds.contains(w.id)) w,
    ],
  );
}

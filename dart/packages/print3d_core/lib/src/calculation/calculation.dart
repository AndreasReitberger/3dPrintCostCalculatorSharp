import 'package:meta/meta.dart';

import '../enums.dart';
import '../json.dart';
import '../models/additions.dart';
import '../models/calculation_attribute.dart';
import '../models/item.dart';
import '../models/print_info.dart';
import '../models/workstep.dart';

/// The input of a cost calculation. Mirrors the non-obsolete properties of
/// `Calculation3dEnhanced` (multi file, multi material via [printInfos]).
///
/// Computed values are not stored here; run [CostCalculator.calculate] to
/// get a [CalculationResult].
@immutable
class Calculation3d {
  const Calculation3d({
    required this.id,
    this.name = '',
    this.state = CalculationState.draft,
    this.created,
    this.customerId,
    this.powerLevel = 0,
    this.failRate = 0,
    this.energyCostsPerkWh = 0,
    this.applyEnergyCost = false,
    this.rates = const [],
    this.printInfos = const [],
    this.workstepUsages = const [],
    this.additionalItems = const [],
    this.customAdditions = const [],
    this.applyEnhancedMarginSettings = false,
    this.excludePrinterCostsFromMarginCalculation = false,
    this.excludeMaterialCostsFromMarginCalculation = false,
    this.excludeWorkstepsFromMarginCalculation = false,
    this.applyMarginToProjectCosts = false,
    this.applyProcedureSpecificAdditions = false,
    this.procedure = Material3dFamily.misc,
    this.procedureAttributes = const [],
    this.procedureAdditions = const [],
  });

  factory Calculation3d.fromJson(Json json) {
    final created = json['created'];
    return Calculation3d(
      id: readId(json, 'id'),
      name: readString(json, 'name'),
      state: readEnum(json, 'state', CalculationState.values, CalculationState.draft),
      created: created is String ? DateTime.parse(created) : null,
      customerId: json['customerId'] is String ? json['customerId']! as String : null,
      powerLevel: readDouble(json, 'powerLevel'),
      failRate: readDouble(json, 'failRate'),
      energyCostsPerkWh: readDouble(json, 'energyCostsPerkWh'),
      applyEnergyCost: readBool(json, 'applyEnergyCost'),
      rates: readList(json, 'rates', CalculationAttribute.fromJson),
      printInfos: readList(json, 'printInfos', Print3dInfo.fromJson),
      workstepUsages: readList(json, 'workstepUsages', WorkstepUsage.fromJson),
      additionalItems: readList(json, 'additionalItems', Item3dUsage.fromJson),
      customAdditions: readList(json, 'customAdditions', CustomAddition.fromJson),
      applyEnhancedMarginSettings: readBool(json, 'applyEnhancedMarginSettings'),
      excludePrinterCostsFromMarginCalculation: readBool(json, 'excludePrinterCostsFromMarginCalculation'),
      excludeMaterialCostsFromMarginCalculation: readBool(json, 'excludeMaterialCostsFromMarginCalculation'),
      excludeWorkstepsFromMarginCalculation: readBool(json, 'excludeWorkstepsFromMarginCalculation'),
      applyMarginToProjectCosts: readBool(json, 'applyMarginToProjectCosts'),
      applyProcedureSpecificAdditions: readBool(json, 'applyProcedureSpecificAdditions'),
      procedure: readEnum(json, 'procedure', Material3dFamily.values, Material3dFamily.misc),
      procedureAttributes: readList(json, 'procedureAttributes', CalculationProcedureAttribute.fromJson),
      procedureAdditions: readList(json, 'procedureAdditions', ProcedureAddition.fromJson),
    );
  }

  final String id;
  final String name;
  final CalculationState state;
  final DateTime? created;
  final String? customerId;

  /// Average power level of the printer in percent (0-100).
  final double powerLevel;

  /// Fail rate in percent; adds extra machine time and material.
  final double failRate;
  final double energyCostsPerkWh;
  final bool applyEnergyCost;

  /// Margin, tax and handling fee settings.
  final List<CalculationAttribute> rates;
  final List<Print3dInfo> printInfos;
  final List<WorkstepUsage> workstepUsages;
  final List<Item3dUsage> additionalItems;
  final List<CustomAddition> customAdditions;
  final bool applyEnhancedMarginSettings;
  final bool excludePrinterCostsFromMarginCalculation;
  final bool excludeMaterialCostsFromMarginCalculation;
  final bool excludeWorkstepsFromMarginCalculation;

  /// Also applies the margin to the project-level costs: worksteps per job,
  /// additional items not linked to a file and general procedure additions.
  final bool applyMarginToProjectCosts;
  final bool applyProcedureSpecificAdditions;
  final Material3dFamily procedure;
  final List<CalculationProcedureAttribute> procedureAttributes;
  final List<ProcedureAddition> procedureAdditions;

  Calculation3d copyWith({
    String? name,
    CalculationState? state,
    DateTime? Function()? created,
    String? Function()? customerId,
    double? powerLevel,
    double? failRate,
    double? energyCostsPerkWh,
    bool? applyEnergyCost,
    List<CalculationAttribute>? rates,
    List<Print3dInfo>? printInfos,
    List<WorkstepUsage>? workstepUsages,
    List<Item3dUsage>? additionalItems,
    List<CustomAddition>? customAdditions,
    bool? applyEnhancedMarginSettings,
    bool? excludePrinterCostsFromMarginCalculation,
    bool? excludeMaterialCostsFromMarginCalculation,
    bool? excludeWorkstepsFromMarginCalculation,
    bool? applyMarginToProjectCosts,
    bool? applyProcedureSpecificAdditions,
    Material3dFamily? procedure,
    List<CalculationProcedureAttribute>? procedureAttributes,
    List<ProcedureAddition>? procedureAdditions,
  }) => Calculation3d(
    id: id,
    name: name ?? this.name,
    state: state ?? this.state,
    created: created != null ? created() : this.created,
    customerId: customerId != null ? customerId() : this.customerId,
    powerLevel: powerLevel ?? this.powerLevel,
    failRate: failRate ?? this.failRate,
    energyCostsPerkWh: energyCostsPerkWh ?? this.energyCostsPerkWh,
    applyEnergyCost: applyEnergyCost ?? this.applyEnergyCost,
    rates: rates ?? this.rates,
    printInfos: printInfos ?? this.printInfos,
    workstepUsages: workstepUsages ?? this.workstepUsages,
    additionalItems: additionalItems ?? this.additionalItems,
    customAdditions: customAdditions ?? this.customAdditions,
    applyEnhancedMarginSettings: applyEnhancedMarginSettings ?? this.applyEnhancedMarginSettings,
    excludePrinterCostsFromMarginCalculation:
        excludePrinterCostsFromMarginCalculation ?? this.excludePrinterCostsFromMarginCalculation,
    excludeMaterialCostsFromMarginCalculation:
        excludeMaterialCostsFromMarginCalculation ?? this.excludeMaterialCostsFromMarginCalculation,
    excludeWorkstepsFromMarginCalculation:
        excludeWorkstepsFromMarginCalculation ?? this.excludeWorkstepsFromMarginCalculation,
    applyMarginToProjectCosts: applyMarginToProjectCosts ?? this.applyMarginToProjectCosts,
    applyProcedureSpecificAdditions: applyProcedureSpecificAdditions ?? this.applyProcedureSpecificAdditions,
    procedure: procedure ?? this.procedure,
    procedureAttributes: procedureAttributes ?? this.procedureAttributes,
    procedureAdditions: procedureAdditions ?? this.procedureAdditions,
  );

  Json toJson() => {
    'id': id,
    'name': name,
    'state': state.name,
    if (created != null) 'created': created!.toIso8601String(),
    if (customerId != null) 'customerId': customerId,
    'powerLevel': powerLevel,
    'failRate': failRate,
    'energyCostsPerkWh': energyCostsPerkWh,
    'applyEnergyCost': applyEnergyCost,
    'rates': [for (final r in rates) r.toJson()],
    'printInfos': [for (final p in printInfos) p.toJson()],
    'workstepUsages': [for (final w in workstepUsages) w.toJson()],
    'additionalItems': [for (final i in additionalItems) i.toJson()],
    'customAdditions': [for (final c in customAdditions) c.toJson()],
    'applyEnhancedMarginSettings': applyEnhancedMarginSettings,
    'excludePrinterCostsFromMarginCalculation': excludePrinterCostsFromMarginCalculation,
    'excludeMaterialCostsFromMarginCalculation': excludeMaterialCostsFromMarginCalculation,
    'excludeWorkstepsFromMarginCalculation': excludeWorkstepsFromMarginCalculation,
    'applyMarginToProjectCosts': applyMarginToProjectCosts,
    'applyProcedureSpecificAdditions': applyProcedureSpecificAdditions,
    'procedure': procedure.name,
    'procedureAttributes': [for (final a in procedureAttributes) a.toJson()],
    'procedureAdditions': [for (final a in procedureAdditions) a.toJson()],
  };

  @override
  bool operator ==(Object other) => other is Calculation3d && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

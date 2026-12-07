import 'package:meta/meta.dart';

import '../enums.dart';
import '../json.dart';

/// A percentage surcharge applied before or after the margin. Mirrors `CustomAddition`.
@immutable
class CustomAddition {
  const CustomAddition({
    required this.id,
    this.name = '',
    this.percentage = 1,
    this.order = 0,
    this.calculationType = CustomAdditionCalculationType.beforeApplyingMargin,
  });

  factory CustomAddition.fromJson(Json json) => CustomAddition(
    id: readId(json, 'id'),
    name: readString(json, 'name'),
    percentage: readDouble(json, 'percentage', 1),
    order: readInt(json, 'order'),
    calculationType: readEnum(
      json,
      'calculationType',
      CustomAdditionCalculationType.values,
      CustomAdditionCalculationType.beforeApplyingMargin,
    ),
  );

  final String id;
  final String name;

  /// Surcharge in percent of the costs so far.
  final double percentage;

  /// Additions with the same order are summed and applied together, in ascending order.
  final int order;
  final CustomAdditionCalculationType calculationType;

  Json toJson() => {
    'id': id,
    'name': name,
    'percentage': percentage,
    'order': order,
    'calculationType': calculationType.name,
  };
}

/// A cost parameter of a [ProcedureAddition]. Mirrors `ProcedureCalculationParameter`.
@immutable
class ProcedureCalculationParameter {
  const ProcedureCalculationParameter({
    this.name = '',
    this.description = '',
    this.type = ProcedureCalculationType.replacementCosts,
    this.quantityInPackage = 1,
    this.amountTakenForCalculation = 1,
    this.price = 0,
    this.wearFactor = 0,
  });

  factory ProcedureCalculationParameter.fromJson(Json json) => ProcedureCalculationParameter(
    name: readString(json, 'name'),
    description: readString(json, 'description'),
    type: readEnum(json, 'type', ProcedureCalculationType.values, ProcedureCalculationType.replacementCosts),
    quantityInPackage: readDouble(json, 'quantityInPackage', 1),
    amountTakenForCalculation: readDouble(json, 'amountTakenForCalculation', 1),
    price: readDouble(json, 'price'),
    wearFactor: readDouble(json, 'wearFactor'),
  );

  final String name;
  final String description;
  final ProcedureCalculationType type;
  final double quantityInPackage;
  final double amountTakenForCalculation;
  final double price;
  final double wearFactor;

  Json toJson() => {
    'name': name,
    'description': description,
    'type': type.name,
    'quantityInPackage': quantityInPackage,
    'amountTakenForCalculation': amountTakenForCalculation,
    'price': price,
    'wearFactor': wearFactor,
  };
}

/// A user defined procedure specific cost (e.g. gloves for resin). Mirrors `ProcedureAddition`.
@immutable
class ProcedureAddition {
  const ProcedureAddition({
    required this.id,
    this.name = '',
    this.description = '',
    this.toolTip = '',
    this.enabled = true,
    this.targetFamily = Material3dFamily.filament,
    this.target = ProcedureAdditionTarget.general,
    this.parameters = const [],
  });

  factory ProcedureAddition.fromJson(Json json) => ProcedureAddition(
    id: readId(json, 'id'),
    name: readString(json, 'name'),
    description: readString(json, 'description'),
    toolTip: readString(json, 'toolTip'),
    enabled: readBool(json, 'enabled', true),
    targetFamily: readEnum(json, 'targetFamily', Material3dFamily.values, Material3dFamily.filament),
    target: readEnum(json, 'target', ProcedureAdditionTarget.values, ProcedureAdditionTarget.general),
    parameters: readList(json, 'parameters', ProcedureCalculationParameter.fromJson),
  );

  final String id;
  final String name;
  final String description;
  final String toolTip;
  final bool enabled;
  final Material3dFamily targetFamily;
  final ProcedureAdditionTarget target;
  final List<ProcedureCalculationParameter> parameters;

  /// Costs of this addition: the sum of all parameters.
  ///
  /// FIX(#271): C# `ProcedureAddition.CalculateCosts()` overwrites the result
  /// with each parameter, so only the last one counts. Pass
  /// [legacyCompatible] to get that behaviour.
  double calculateCosts({bool legacyCompatible = false}) {
    double costs = 0;
    for (final p in parameters) {
      final double value;
      // FIX(#286): a package quantity of 0 gives no costs instead of a
      // division by zero.
      if (p.quantityInPackage <= 0) {
        value = 0;
      } else {
        switch (p.type) {
          case ProcedureCalculationType.replacementCosts:
            value = ((p.price / p.quantityInPackage) / 100) * p.wearFactor;
          case ProcedureCalculationType.consumableGoods:
            value = (p.price / p.quantityInPackage) * p.amountTakenForCalculation;
          case ProcedureCalculationType.machineCosts:
            continue;
        }
      }
      costs = legacyCompatible ? value : costs + value;
    }
    return costs;
  }

  Json toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'toolTip': toolTip,
    'enabled': enabled,
    'targetFamily': targetFamily.name,
    'target': target.name,
    'parameters': [for (final p in parameters) p.toJson()],
  };
}

/// Mirrors `CalculationProcedureParameter`.
@immutable
class CalculationProcedureParameter {
  const CalculationProcedureParameter({required this.type, this.value = 0});

  factory CalculationProcedureParameter.fromJson(Json json) => CalculationProcedureParameter(
    type: readEnum(json, 'type', ProcedureParameter.values, ProcedureParameter.custom),
    value: readDouble(json, 'value'),
  );

  final ProcedureParameter type;
  final double value;

  Json toJson() => {'type': type.name, 'value': value};
}

/// Procedure specific settings of a calculation. Mirrors `CalculationProcedureAttribute`.
@immutable
class CalculationProcedureAttribute {
  const CalculationProcedureAttribute({
    this.family = Material3dFamily.filament,
    required this.attribute,
    this.parameters = const [],
    this.level = CalculationLevel.printer,
    this.perPiece = false,
    this.perFile = false,
  });

  factory CalculationProcedureAttribute.fromJson(Json json) => CalculationProcedureAttribute(
    family: readEnum(json, 'family', Material3dFamily.values, Material3dFamily.filament),
    attribute: readEnum(json, 'attribute', ProcedureAttribute.values, ProcedureAttribute.custom),
    parameters: readList(json, 'parameters', CalculationProcedureParameter.fromJson),
    level: readEnum(json, 'level', CalculationLevel.values, CalculationLevel.printer),
    perPiece: readBool(json, 'perPiece'),
    perFile: readBool(json, 'perFile'),
  );

  final Material3dFamily family;
  final ProcedureAttribute attribute;
  final List<CalculationProcedureParameter> parameters;
  final CalculationLevel level;
  final bool perPiece;
  final bool perFile;

  Json toJson() => {
    'family': family.name,
    'attribute': attribute.name,
    'parameters': [for (final p in parameters) p.toJson()],
    'level': level.name,
    'perPiece': perPiece,
    'perFile': perFile,
  };
}

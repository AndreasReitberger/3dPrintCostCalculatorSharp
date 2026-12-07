/// Enums ported 1:1 from `AndreasReitberger.Print3d.Core.Enums`.
///
/// The declaration order matches the C# declaration order, so `index`
/// equals the integer value stored by the C# library (except where noted).
library;

/// Type of a [CalculationAttribute]. Mirrors `CalculationAttributeType`.
enum CalculationAttributeType {
  all,
  machine,
  material,
  energy,
  workstep,
  margin,
  tax,
  customAddition,
  fixCost,
  procedureSpecificAddition,
  additionalItem,
  handlingFee,
}

/// Mirrors `CalculationAttributeItem`.
enum CalculationAttributeItem { defaultItem, failRate, tax, margin, powderRefresh }

/// Mirrors `CalculationAttributeTarget`.
enum CalculationAttributeTarget { printTime, material, fee, file, project }

/// Mirrors `CalculationLevel`.
enum CalculationLevel { printer, material, workstep, calculation }

/// Mirrors `CalculationState`.
enum CalculationState { draft, open, sent, approved, declined, done }

/// Mirrors `CalculationType` (how a workstep is billed).
enum CalculationType { perHour, perJob, perPiece }

/// Mirrors `CustomAdditionCalculationType`.
enum CustomAdditionCalculationType { beforeApplyingMargin, afterApplyingMargin }

/// Mirrors `Material3dFamily`.
enum Material3dFamily { filament, resin, powder, misc }

/// Mirrors `Printer3dType`.
enum Printer3dType { fdm, sla, dlp, cdlp, mj, npj, dod, bj, mjf, sls, slm, dmls, ebm, lens, ebam }

/// Mirrors `ProcedureAdditionTarget`.
enum ProcedureAdditionTarget { general, machine, material }

/// Mirrors `ProcedureAttribute`.
enum ProcedureAttribute {
  nozzleTemperature,
  nozzleWear,
  printSheetWear,
  heatedBedTemperature,
  multiMaterial,
  drying,
  glovesCosts,
  washingCosts,
  curingCosts,
  filterCosts,
  resinTankWear,
  materialRefreshingRatio,
  granulation,
  tensileStrength,
  elongationAtBreak,
  impactResistance,
  shoreHardness,
  meltingPoint,
  custom,
}

/// Mirrors `ProcedureCalculationType`.
enum ProcedureCalculationType { replacementCosts, consumableGoods, machineCosts }

/// Mirrors `ProcedureParameter`. The C# values of [custom] (998) and
/// [plainCosts] (999) are available through [value].
enum ProcedureParameter {
  minPowderNeeded(0, 'MinPowderNeeded'),
  gloveCosts(1, 'GloveCosts'),
  washingCosts(2, 'WashingCosts'),
  curingCosts(3, 'CuringCosts'),
  filterCosts(4, 'FilterCosts'),
  nozzleWearCosts(5, 'NozzleWearCosts'),
  printSheetWearCosts(6, 'PrintSheetWearCosts'),
  multiMaterialChangeCosts(7, 'MultiMaterialChangeCosts'),
  multiMaterialCalculation(8, 'MultiMaterialCalculation'),
  resinTankWearCosts(9, 'ResinTankWearCosts'),
  filamentDryingCosts(10, 'FilamentDryingCosts'),
  custom(998, 'Custom'),
  plainCosts(999, 'PlainCosts');

  const ProcedureParameter(this.value, this.csharpName);

  /// Integer value used by the C# library.
  final int value;

  /// The C# enum member name. The calculation uses it as attribute name
  /// (`parameter.Type.ToString()` in C#).
  final String csharpName;
}

/// Mirrors `ProcedureSpecificCalculationType`.
enum ProcedureSpecificCalculationType { perLayer, perPart, perHour, perOrder }

/// Mirrors `Unit` (file `Unit3d.cs`).
enum Unit3d {
  gram(1),
  kilogram(1000),
  metricTons(1000 * 1000),
  milliliters(1),
  liters(1000);

  const Unit3d(this.factor);

  /// Factor to the base unit (gram or milliliter). Mirrors `UnitFactor.GetUnitFactor`.
  final int factor;
}

/// Mirrors `WorkstepType`.
enum WorkstepType { pre, post, misc }

/// Mirrors `WorkstepUsageParameterType`.
enum WorkstepUsageParameterType { duration, quantity }

/// Parses an enum value from its Dart name. Throws [ArgumentError] for unknown names.
T enumByName<T extends Enum>(List<T> values, Object? name) {
  if (name is! String) {
    throw ArgumentError.value(name, 'name', 'Expected an enum name');
  }
  for (final v in values) {
    if (v.name == name) return v;
  }
  throw ArgumentError.value(name, 'name', 'Unknown ${T.toString()} value');
}

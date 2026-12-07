import 'package:meta/meta.dart';

import '../enums.dart';
import '../json.dart';
import 'manufacturer.dart';

/// Hourly machine rate of a printer. Mirrors `HourlyMachineRate`, including
/// the formulas of `CalcDepreciation`, `CalcInterest`, `GetMachineHourRate`
/// and `GetTotalCosts`.
@immutable
class HourlyMachineRate {
  const HourlyMachineRate({
    required this.id,
    this.name = '',
    this.perYear = true,
    this.machineHours = 0,
    this.replacementCosts = 0,
    this.usefulLifeYears = 4,
    this.interestRate = 3,
    this.maintenanceCosts = 0,
    this.locationCosts = 0,
    this.energyCosts = 0,
    this.additionalCosts = 0,
    this.maintenanceCostsVariable = 0,
    this.energyCostsVariable = 0,
    this.additionalCostsVariable = 0,
    this.fixMachineHourRate = -1,
  });

  factory HourlyMachineRate.fromJson(Json json) => HourlyMachineRate(
    id: readId(json, 'id'),
    name: readString(json, 'name'),
    perYear: readBool(json, 'perYear', true),
    machineHours: readDouble(json, 'machineHours'),
    replacementCosts: readDouble(json, 'replacementCosts'),
    usefulLifeYears: readInt(json, 'usefulLifeYears', 4),
    interestRate: readDouble(json, 'interestRate', 3),
    maintenanceCosts: readDouble(json, 'maintenanceCosts'),
    locationCosts: readDouble(json, 'locationCosts'),
    energyCosts: readDouble(json, 'energyCosts'),
    additionalCosts: readDouble(json, 'additionalCosts'),
    maintenanceCostsVariable: readDouble(json, 'maintenanceCostsVariable'),
    energyCostsVariable: readDouble(json, 'energyCostsVariable'),
    additionalCostsVariable: readDouble(json, 'additionalCostsVariable'),
    fixMachineHourRate: readDouble(json, 'fixMachineHourRate', -1),
  );

  final String id;
  final String name;

  /// `true`: costs and [machineHours] are per year, `false`: per month.
  final bool perYear;
  final double machineHours;
  final double replacementCosts;
  final int usefulLifeYears;

  /// Interest rate in percent.
  final double interestRate;
  final double maintenanceCosts;
  final double locationCosts;
  final double energyCosts;
  final double additionalCosts;
  final double maintenanceCostsVariable;
  final double energyCostsVariable;
  final double additionalCostsVariable;

  /// A fixed rate; any value >= 0 overrides the computed rate.
  final double fixMachineHourRate;

  double get depreciation => (replacementCosts == 0 || usefulLifeYears == 0) ? 0 : replacementCosts / usefulLifeYears;

  double get interest => (replacementCosts == 0 || interestRate == 0) ? 0 : (replacementCosts / 2) / 100 * interestRate;

  /// The rate per machine hour (`CalcMachineHourRate`).
  double get machineHourRate {
    if (fixMachineHourRate >= 0) return fixMachineHourRate;
    if (machineHours <= 0) return 0;
    final f = perYear ? 1.0 : 12.0;
    return (depreciation +
            interest +
            (maintenanceCosts + locationCosts + energyCosts + additionalCosts) * f +
            (maintenanceCostsVariable + energyCostsVariable + additionalCostsVariable) * f) /
        (machineHours * f);
  }

  /// Total costs over the useful life (`TotalCosts`).
  double get totalCosts {
    final f = perYear ? 1.0 : 12.0;
    return replacementCosts +
        (interest +
                ((maintenanceCosts + locationCosts + energyCosts + additionalCosts) +
                        (maintenanceCostsVariable + energyCostsVariable + additionalCostsVariable)) *
                    f) *
            usefulLifeYears;
  }

  HourlyMachineRate copyWith({
    String? name,
    bool? perYear,
    double? machineHours,
    double? replacementCosts,
    int? usefulLifeYears,
    double? interestRate,
    double? maintenanceCosts,
    double? locationCosts,
    double? energyCosts,
    double? additionalCosts,
    double? maintenanceCostsVariable,
    double? energyCostsVariable,
    double? additionalCostsVariable,
    double? fixMachineHourRate,
  }) => HourlyMachineRate(
    id: id,
    name: name ?? this.name,
    perYear: perYear ?? this.perYear,
    machineHours: machineHours ?? this.machineHours,
    replacementCosts: replacementCosts ?? this.replacementCosts,
    usefulLifeYears: usefulLifeYears ?? this.usefulLifeYears,
    interestRate: interestRate ?? this.interestRate,
    maintenanceCosts: maintenanceCosts ?? this.maintenanceCosts,
    locationCosts: locationCosts ?? this.locationCosts,
    energyCosts: energyCosts ?? this.energyCosts,
    additionalCosts: additionalCosts ?? this.additionalCosts,
    maintenanceCostsVariable: maintenanceCostsVariable ?? this.maintenanceCostsVariable,
    energyCostsVariable: energyCostsVariable ?? this.energyCostsVariable,
    additionalCostsVariable: additionalCostsVariable ?? this.additionalCostsVariable,
    fixMachineHourRate: fixMachineHourRate ?? this.fixMachineHourRate,
  );

  Json toJson() => {
    'id': id,
    'name': name,
    'perYear': perYear,
    'machineHours': machineHours,
    'replacementCosts': replacementCosts,
    'usefulLifeYears': usefulLifeYears,
    'interestRate': interestRate,
    'maintenanceCosts': maintenanceCosts,
    'locationCosts': locationCosts,
    'energyCosts': energyCosts,
    'additionalCosts': additionalCosts,
    'maintenanceCostsVariable': maintenanceCostsVariable,
    'energyCostsVariable': energyCostsVariable,
    'additionalCostsVariable': additionalCostsVariable,
    'fixMachineHourRate': fixMachineHourRate,
  };
}

/// A 3D printer. Mirrors `Printer3d`.
@immutable
class Printer3d {
  const Printer3d({
    required this.id,
    this.model = '',
    this.type = Printer3dType.fdm,
    this.manufacturer,
    this.price = 0,
    this.tax = 0,
    this.priceIncludesTax = true,
    this.uri = '',
    this.materialType = Material3dFamily.filament,
    this.powerConsumption = 0,
    this.width = 1,
    this.depth = 1,
    this.height = 1,
    this.hourlyMachineRate,
    this.note = '',
  });

  factory Printer3d.fromJson(Json json) {
    final manufacturer = readObject(json, 'manufacturer');
    final rate = readObject(json, 'hourlyMachineRate');
    return Printer3d(
      id: readId(json, 'id'),
      model: readString(json, 'model'),
      type: readEnum(json, 'type', Printer3dType.values, Printer3dType.fdm),
      manufacturer: manufacturer == null ? null : Manufacturer.fromJson(manufacturer),
      price: readDouble(json, 'price'),
      tax: readDouble(json, 'tax'),
      priceIncludesTax: readBool(json, 'priceIncludesTax', true),
      uri: readString(json, 'uri'),
      materialType: readEnum(json, 'materialType', Material3dFamily.values, Material3dFamily.filament),
      powerConsumption: readDouble(json, 'powerConsumption'),
      width: readDouble(json, 'width', 1),
      depth: readDouble(json, 'depth', 1),
      height: readDouble(json, 'height', 1),
      hourlyMachineRate: rate == null ? null : HourlyMachineRate.fromJson(rate),
      note: readString(json, 'note'),
    );
  }

  final String id;
  final String model;
  final Printer3dType type;
  final Manufacturer? manufacturer;
  final double price;
  final double tax;
  final bool priceIncludesTax;
  final String uri;

  /// Material family the printer processes; selects procedure additions.
  final Material3dFamily materialType;

  /// Power consumption in watts.
  final double powerConsumption;
  final double width;
  final double depth;
  final double height;
  final HourlyMachineRate? hourlyMachineRate;
  final String note;

  /// Display name: `"<manufacturer>, <model>"` or just the model.
  String get name {
    final m = manufacturer?.name ?? '';
    return m.isNotEmpty ? '$m, $model' : model;
  }

  /// Build volume, rounded to two digits like `Math.Round(..., 2)`.
  double get volume => roundHalfEven(width * depth * height, 2);

  Printer3d copyWith({
    String? model,
    Printer3dType? type,
    Manufacturer? Function()? manufacturer,
    double? price,
    double? tax,
    bool? priceIncludesTax,
    String? uri,
    Material3dFamily? materialType,
    double? powerConsumption,
    double? width,
    double? depth,
    double? height,
    HourlyMachineRate? Function()? hourlyMachineRate,
    String? note,
  }) => Printer3d(
    id: id,
    model: model ?? this.model,
    type: type ?? this.type,
    manufacturer: manufacturer != null ? manufacturer() : this.manufacturer,
    price: price ?? this.price,
    tax: tax ?? this.tax,
    priceIncludesTax: priceIncludesTax ?? this.priceIncludesTax,
    uri: uri ?? this.uri,
    materialType: materialType ?? this.materialType,
    powerConsumption: powerConsumption ?? this.powerConsumption,
    width: width ?? this.width,
    depth: depth ?? this.depth,
    height: height ?? this.height,
    hourlyMachineRate: hourlyMachineRate != null ? hourlyMachineRate() : this.hourlyMachineRate,
    note: note ?? this.note,
  );

  Json toJson() => {
    'id': id,
    'model': model,
    'type': type.name,
    if (manufacturer != null) 'manufacturer': manufacturer!.toJson(),
    'price': price,
    'tax': tax,
    'priceIncludesTax': priceIncludesTax,
    'uri': uri,
    'materialType': materialType.name,
    'powerConsumption': powerConsumption,
    'width': width,
    'depth': depth,
    'height': height,
    if (hourlyMachineRate != null) 'hourlyMachineRate': hourlyMachineRate!.toJson(),
    'note': note,
  };

  @override
  bool operator ==(Object other) => other is Printer3d && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

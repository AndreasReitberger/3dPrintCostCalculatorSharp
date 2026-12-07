import 'package:meta/meta.dart';

import '../enums.dart';
import '../json.dart';
import 'manufacturer.dart';

/// A procedure specific attribute of a material, for example the powder
/// refreshing ratio. Mirrors `Material3dProcedureAttribute`.
@immutable
class Material3dProcedureAttribute {
  const Material3dProcedureAttribute({
    required this.id,
    this.family = Material3dFamily.filament,
    required this.attribute,
    this.value = 0,
  });

  factory Material3dProcedureAttribute.fromJson(Json json) => Material3dProcedureAttribute(
    id: readId(json, 'id'),
    family: readEnum(json, 'family', Material3dFamily.values, Material3dFamily.filament),
    attribute: readEnum(json, 'attribute', ProcedureAttribute.values, ProcedureAttribute.custom),
    value: readDouble(json, 'value'),
  );

  final String id;
  final Material3dFamily family;
  final ProcedureAttribute attribute;
  final double value;

  Json toJson() => {'id': id, 'family': family.name, 'attribute': attribute.name, 'value': value};
}

/// A material (filament, resin, powder, ...). Mirrors `Material3d`.
@immutable
class Material3d {
  const Material3d({
    required this.id,
    this.name = '',
    this.sku = '',
    this.unit = Unit3d.kilogram,
    this.packageSize = 1,
    this.density = 1,
    this.factorLToKg = 1,
    this.procedureAttributes = const [],
    this.manufacturer,
    this.materialFamily = Material3dFamily.filament,
    this.unitPrice = 0,
    this.tax = 0,
    this.priceIncludesTax = true,
    this.uri = '',
    this.colorCode = '',
    this.note = '',
    this.safetyDatasheet = '',
    this.technicalDatasheet = '',
    this.spoolWeightUnit = Unit3d.gram,
    this.spoolWeight = 200,
  });

  factory Material3d.fromJson(Json json) {
    final manufacturer = readObject(json, 'manufacturer');
    return Material3d(
      id: readId(json, 'id'),
      name: readString(json, 'name'),
      sku: readString(json, 'sku'),
      unit: readEnum(json, 'unit', Unit3d.values, Unit3d.kilogram),
      packageSize: readDouble(json, 'packageSize', 1),
      density: readDouble(json, 'density', 1),
      factorLToKg: readDouble(json, 'factorLToKg', 1),
      procedureAttributes: readList(json, 'procedureAttributes', Material3dProcedureAttribute.fromJson),
      manufacturer: manufacturer == null ? null : Manufacturer.fromJson(manufacturer),
      materialFamily: readEnum(json, 'materialFamily', Material3dFamily.values, Material3dFamily.filament),
      unitPrice: readDouble(json, 'unitPrice'),
      tax: readDouble(json, 'tax'),
      priceIncludesTax: readBool(json, 'priceIncludesTax', true),
      uri: readString(json, 'uri'),
      colorCode: readString(json, 'colorCode'),
      note: readString(json, 'note'),
      safetyDatasheet: readString(json, 'safetyDatasheet'),
      technicalDatasheet: readString(json, 'technicalDatasheet'),
      spoolWeightUnit: readEnum(json, 'spoolWeightUnit', Unit3d.values, Unit3d.gram),
      spoolWeight: readDouble(json, 'spoolWeight', 200),
    );
  }

  final String id;
  final String name;
  final String sku;

  /// Unit of [packageSize].
  final Unit3d unit;
  final double packageSize;

  /// Density in g/cm³; used to derive the weight from a file volume.
  final double density;
  final double factorLToKg;
  final List<Material3dProcedureAttribute> procedureAttributes;
  final Manufacturer? manufacturer;
  final Material3dFamily materialFamily;

  /// Price of one package of [packageSize] [unit].
  final double unitPrice;
  final double tax;
  final bool priceIncludesTax;
  final String uri;
  final String colorCode;
  final String note;
  final String safetyDatasheet;
  final String technicalDatasheet;
  final Unit3d spoolWeightUnit;
  final double spoolWeight;

  /// Price per gram (or milliliter), as used by the calculation.
  double get pricePerGram => unitPrice / (packageSize * unit.factor.toDouble());

  Material3d copyWith({
    String? name,
    String? sku,
    Unit3d? unit,
    double? packageSize,
    double? density,
    double? factorLToKg,
    List<Material3dProcedureAttribute>? procedureAttributes,
    Manufacturer? Function()? manufacturer,
    Material3dFamily? materialFamily,
    double? unitPrice,
    double? tax,
    bool? priceIncludesTax,
    String? uri,
    String? colorCode,
    String? note,
    String? safetyDatasheet,
    String? technicalDatasheet,
    Unit3d? spoolWeightUnit,
    double? spoolWeight,
  }) => Material3d(
    id: id,
    name: name ?? this.name,
    sku: sku ?? this.sku,
    unit: unit ?? this.unit,
    packageSize: packageSize ?? this.packageSize,
    density: density ?? this.density,
    factorLToKg: factorLToKg ?? this.factorLToKg,
    procedureAttributes: procedureAttributes ?? this.procedureAttributes,
    manufacturer: manufacturer != null ? manufacturer() : this.manufacturer,
    materialFamily: materialFamily ?? this.materialFamily,
    unitPrice: unitPrice ?? this.unitPrice,
    tax: tax ?? this.tax,
    priceIncludesTax: priceIncludesTax ?? this.priceIncludesTax,
    uri: uri ?? this.uri,
    colorCode: colorCode ?? this.colorCode,
    note: note ?? this.note,
    safetyDatasheet: safetyDatasheet ?? this.safetyDatasheet,
    technicalDatasheet: technicalDatasheet ?? this.technicalDatasheet,
    spoolWeightUnit: spoolWeightUnit ?? this.spoolWeightUnit,
    spoolWeight: spoolWeight ?? this.spoolWeight,
  );

  Json toJson() => {
    'id': id,
    'name': name,
    'sku': sku,
    'unit': unit.name,
    'packageSize': packageSize,
    'density': density,
    'factorLToKg': factorLToKg,
    'procedureAttributes': [for (final a in procedureAttributes) a.toJson()],
    if (manufacturer != null) 'manufacturer': manufacturer!.toJson(),
    'materialFamily': materialFamily.name,
    'unitPrice': unitPrice,
    'tax': tax,
    'priceIncludesTax': priceIncludesTax,
    'uri': uri,
    'colorCode': colorCode,
    'note': note,
    'safetyDatasheet': safetyDatasheet,
    'technicalDatasheet': technicalDatasheet,
    'spoolWeightUnit': spoolWeightUnit.name,
    'spoolWeight': spoolWeight,
  };

  @override
  bool operator ==(Object other) => other is Material3d && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Share of a material used by a print file. Mirrors `Material3dUsage`.
@immutable
class Material3dUsage {
  const Material3dUsage({required this.id, this.material, this.percentageValue = 1});

  factory Material3dUsage.fromJson(Json json) {
    final material = readObject(json, 'material');
    return Material3dUsage(
      id: readId(json, 'id'),
      material: material == null ? null : Material3d.fromJson(material),
      percentageValue: readDouble(json, 'percentageValue', 1),
    );
  }

  final String id;
  final Material3d? material;

  /// Share between 0 and 1 (1 = 100 %).
  final double percentageValue;

  double get percentage => percentageValue * 100;

  Material3dUsage copyWith({Material3d? Function()? material, double? percentageValue}) => Material3dUsage(
    id: id,
    material: material != null ? material() : this.material,
    percentageValue: percentageValue ?? this.percentageValue,
  );

  Json toJson() => {'id': id, if (material != null) 'material': material!.toJson(), 'percentageValue': percentageValue};
}

import 'package:meta/meta.dart';

import '../enums.dart';
import '../json.dart';

/// A single value of a calculation: an input rate (margin, tax, handling
/// fee) or a computed line (print time, material usage, cost). Mirrors
/// `CalculationAttribute`.
@immutable
class CalculationAttribute {
  const CalculationAttribute({
    this.attribute = '',
    this.type = CalculationAttributeType.all,
    this.item = CalculationAttributeItem.defaultItem,
    this.target = CalculationAttributeTarget.printTime,
    this.value = 0,
    this.fileId = emptyId,
    this.fileName = '',
    this.linkedId = emptyId,
    this.isPercentageValue = false,
    this.applyPerFile = false,
    this.skipForCalculation = false,
    this.skipForMargin = false,
  });

  factory CalculationAttribute.fromJson(Json json) => CalculationAttribute(
    attribute: readString(json, 'attribute'),
    type: readEnum(json, 'type', CalculationAttributeType.values, CalculationAttributeType.all),
    item: readEnum(json, 'item', CalculationAttributeItem.values, CalculationAttributeItem.defaultItem),
    target: readEnum(json, 'target', CalculationAttributeTarget.values, CalculationAttributeTarget.printTime),
    value: readDouble(json, 'value'),
    fileId: readString(json, 'fileId', emptyId),
    fileName: readString(json, 'fileName'),
    linkedId: readString(json, 'linkedId', emptyId),
    isPercentageValue: readBool(json, 'isPercentageValue'),
    applyPerFile: readBool(json, 'applyPerFile'),
    skipForCalculation: readBool(json, 'skipForCalculation'),
    skipForMargin: readBool(json, 'skipForMargin'),
  );

  final String attribute;
  final CalculationAttributeType type;
  final CalculationAttributeItem item;
  final CalculationAttributeTarget target;
  final double value;
  final String fileId;
  final String fileName;
  final String linkedId;
  final bool isPercentageValue;
  final bool applyPerFile;
  final bool skipForCalculation;
  final bool skipForMargin;

  Json toJson() => {
    'attribute': attribute,
    'type': type.name,
    'item': item.name,
    'target': target.name,
    'value': value,
    'fileId': fileId,
    'fileName': fileName,
    'linkedId': linkedId,
    'isPercentageValue': isPercentageValue,
    'applyPerFile': applyPerFile,
    'skipForCalculation': skipForCalculation,
    'skipForMargin': skipForMargin,
  };

  @override
  String toString() => 'CalculationAttribute($attribute, ${type.name}, ${item.name}, $value)';
}

import 'package:meta/meta.dart';

import '../enums.dart';
import '../json.dart';
import '../models/calculation_attribute.dart';

/// The outcome of [CostCalculator.calculate]. Holds the same lists the C#
/// `Calculation3dEnhanced` fills in `CalculateCosts()`.
@immutable
class CalculationResult {
  const CalculationResult({
    required this.printTimes,
    required this.materialUsages,
    required this.overallMaterialCosts,
    required this.overallPrinterCosts,
    required this.costs,
    required this.totalQuantity,
    required this.totalVolume,
  });

  /// Machine time per file in hours (incl. fail rate lines).
  final List<CalculationAttribute> printTimes;

  /// Material per file in gram (incl. fail rate lines).
  final List<CalculationAttribute> materialUsages;
  final List<CalculationAttribute> overallMaterialCosts;
  final List<CalculationAttribute> overallPrinterCosts;

  /// All other cost lines: fees, worksteps, items, additions, margin, tax.
  final List<CalculationAttribute> costs;
  final int totalQuantity;
  final double totalVolume;

  /// Sum of all cost lines (`TotalCosts`).
  double get totalCosts => getTotalCosts();

  double get totalPrintTime => _sum(printTimes.map((e) => e.value));

  double get totalMaterialUsed => _sum(materialUsages.map((e) => e.value));

  /// Sum of costs, optionally restricted to a file and/or a type. Mirrors
  /// `GetTotalCosts(Guid fileId, CalculationAttributeType type)`; an empty
  /// [fileId] means all files. Lines are summed in the C# order: costs,
  /// printer costs, material costs.
  double getTotalCosts({String fileId = emptyId, CalculationAttributeType type = CalculationAttributeType.all}) =>
      totalOf(costs, overallPrinterCosts, overallMaterialCosts, fileId: fileId, type: type);

  /// Shared implementation, also used while the calculation is running.
  static double totalOf(
    List<CalculationAttribute> costs,
    List<CalculationAttribute> printerCosts,
    List<CalculationAttribute> materialCosts, {
    String fileId = emptyId,
    CalculationAttributeType type = CalculationAttributeType.all,
  }) {
    bool match(CalculationAttribute a) =>
        (type == CalculationAttributeType.all || a.type == type) && (fileId == emptyId || a.fileId == fileId);
    double total = 0;
    for (final a in costs) {
      if (match(a)) total += a.value;
    }
    for (final a in printerCosts) {
      if (match(a)) total += a.value;
    }
    for (final a in materialCosts) {
      if (match(a)) total += a.value;
    }
    return total;
  }

  static double _sum(Iterable<double> values) {
    double total = 0;
    for (final v in values) {
      total += v;
    }
    return total;
  }

  Json toJson() => {
    'printTimes': [for (final a in printTimes) a.toJson()],
    'materialUsages': [for (final a in materialUsages) a.toJson()],
    'overallMaterialCosts': [for (final a in overallMaterialCosts) a.toJson()],
    'overallPrinterCosts': [for (final a in overallPrinterCosts) a.toJson()],
    'costs': [for (final a in costs) a.toJson()],
    'totalCosts': totalCosts,
    'totalPrintTime': totalPrintTime,
    'totalMaterialUsed': totalMaterialUsed,
    'totalVolume': totalVolume,
    'totalQuantity': totalQuantity,
  };
}

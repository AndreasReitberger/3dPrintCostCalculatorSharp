import 'package:collection/collection.dart';

import '../enums.dart';
import '../json.dart';
import '../models/calculation_attribute.dart';
import 'calculation.dart';
import 'calculation_result.dart';
import 'csharp_quirk.dart';

/// Thrown when the material shares of a print info do not add up to a value
/// in (0, 1]. Mirrors the `ArgumentOutOfRangeException` of the C# library.
class MaterialShareException implements Exception {
  MaterialShareException(this.total);

  final double total;

  @override
  String toString() =>
      'MaterialShareException: the overall percentage of the material usage must be in (0, 1], got $total';
}

/// Port of `Calculation3dEnhanced.CalculateCosts()`.
///
/// The order of all operations and additions is kept identical to the C#
/// implementation, so the results match bit for bit in the parity tests.
///
/// Four errors of the C# library (version 2.0.0) are corrected here and
/// marked with `FIX(#n)`, where `#n` is the issue in the C# repository:
///
/// - #268: files with several materials are over-priced.
/// - #269: the powder refresh uses the printed amount of the first file.
/// - #270: the margin base subtracts the rate value instead of the cost.
/// - #271: procedure additions only keep their last parameter.
///
/// Each error can be reproduced with [CSharpQuirk]. `legacyCompatible: true`
/// reproduces all of them, which matches C# version 2.0.0 exactly, for
/// example to compare with totals stored by the MAUI app.
abstract final class CostCalculator {
  static const _handlingFee = 'HandlingFee';

  /// Rounding error allowed when the material shares of a print info are
  /// checked against 1 (= 100 %).
  static const materialShareTolerance = 1e-9;

  /// Calculates the costs of [c].
  ///
  /// [quirks] selects the C# errors to reproduce. When it is null,
  /// [legacyCompatible] selects all of them (true) or none (false).
  static CalculationResult calculate(Calculation3d c, {bool legacyCompatible = false, Set<CSharpQuirk>? quirks}) {
    final q = quirks ?? (legacyCompatible ? CSharpQuirk.values.toSet() : const <CSharpQuirk>{});
    final lastParameterOnly = q.contains(CSharpQuirk.procedureAdditionLastParameter);
    final linesByFileId = q.contains(CSharpQuirk.sameFileInSeveralPrintInfos);
    final printTimes = <CalculationAttribute>[];
    final materialUsages = <CalculationAttribute>[];
    final materialCosts = <CalculationAttribute>[];
    final printerCosts = <CalculationAttribute>[];
    final costs = <CalculationAttribute>[];

    double totalFor(String fileId, [CalculationAttributeType type = CalculationAttributeType.all]) =>
        CalculationResult.totalOf(costs, printerCosts, materialCosts, fileId: fileId, type: type);

    final handlingFee = c.rates.firstWhereOrNull(
      (r) => r.attribute == _handlingFee || r.type == CalculationAttributeType.handlingFee,
    );
    final margin = c.rates.firstWhereOrNull((r) => r.type == CalculationAttributeType.margin);
    final tax = c.rates.firstWhereOrNull((r) => r.type == CalculationAttributeType.tax);

    for (final info in c.printInfos) {
      final fileUsage = info.fileUsage;
      final file = fileUsage?.file;
      if (fileUsage == null || file == null) continue;

      // FIX(#280): the lines of this print info start here. C# selected them by
      // file id, which also picks up earlier print infos with the same file.
      final printTimesStart = printTimes.length;
      final costsStart = costs.length;
      final printerCostsStart = printerCosts.length;
      final materialCostsStart = materialCosts.length;
      double infoTotal([CalculationAttributeType type = CalculationAttributeType.all]) => linesByFileId
          ? totalFor(file.id, type)
          : CalculationResult.totalOf(
              costs.sublist(costsStart),
              printerCosts.sublist(printerCostsStart),
              materialCosts.sublist(materialCostsStart),
              type: type,
            );

      final double printTime =
          file.printTime *
          (fileUsage.multiplyPrintTimeWithQuantity ? fileUsage.quantity * fileUsage.printTimeQuantityFactor : 1.0);
      printTimes.add(
        CalculationAttribute(
          attribute: file.fileName,
          value: printTime,
          type: CalculationAttributeType.machine,
          item: CalculationAttributeItem.defaultItem,
          target: CalculationAttributeTarget.file,
          fileId: file.id,
          fileName: file.fileName,
        ),
      );

      if (handlingFee != null && handlingFee.value > 0 && handlingFee.applyPerFile) {
        costs.add(
          CalculationAttribute(
            attribute: _handlingFee,
            type: CalculationAttributeType.fixCost,
            target: CalculationAttributeTarget.file,
            value: handlingFee.value * fileUsage.quantity,
            fileId: file.id,
            fileName: file.fileName,
          ),
        );
      }
      if (c.failRate > 0) {
        printTimes.add(
          CalculationAttribute(
            attribute: '${file.fileName}_FailRate',
            type: CalculationAttributeType.machine,
            item: CalculationAttributeItem.failRate,
            target: CalculationAttributeTarget.file,
            value: printTime * c.failRate / 100,
            fileId: file.id,
            fileName: file.fileName,
          ),
        );
      }

      double percentageUsage = 0;
      for (final mu in info.materials) {
        percentageUsage += mu.percentageValue;
      }
      // FIX(#283): allow a rounding error, e.g. 0.34 + 0.56 + 0.1 = 1.0000000000000002.
      if (percentageUsage > 1 + materialShareTolerance || percentageUsage <= 0) {
        throw MaterialShareException(percentageUsage);
      }

      for (final materialUsageInfo in info.materials) {
        final material = materialUsageInfo.material;
        if (material == null) continue;

        double weight = 0;
        final fileWeight = file.weight;
        if (file.volume > 0) {
          weight = file.volume * material.density;
        } else if (fileWeight != null) {
          weight = fileWeight.weight * fileWeight.unit.factor.toDouble();
        }
        // Needed material in g
        final double used = weight * fileUsage.quantity * materialUsageInfo.percentageValue;
        // Usage lines of this material only; they are priced below.
        final currentUsages = <CalculationAttribute>[];
        currentUsages.add(
          CalculationAttribute(
            attribute: material.name,
            value: used,
            type: CalculationAttributeType.material,
            item: CalculationAttributeItem.defaultItem,
            target: CalculationAttributeTarget.file,
            fileId: file.id,
            fileName: file.fileName,
          ),
        );
        if (c.failRate > 0) {
          currentUsages.add(
            CalculationAttribute(
              attribute: '${material.name}_FailRate',
              value: used * c.failRate / 100,
              type: CalculationAttributeType.material,
              item: CalculationAttributeItem.failRate,
              target: CalculationAttributeTarget.file,
              fileId: file.id,
              fileName: file.fileName,
            ),
          );
        }
        materialUsages.addAll(currentUsages);

        double refreshed = 0;
        if (c.applyProcedureSpecificAdditions) {
          if (material.materialFamily == Material3dFamily.powder) {
            final attribute = c.procedureAttributes.firstWhereOrNull(
              (a) => a.attribute == ProcedureAttribute.materialRefreshingRatio && a.level == CalculationLevel.material,
            );
            final minPowderNeeded = attribute?.parameters.firstWhereOrNull(
              (p) => p.type == ProcedureParameter.minPowderNeeded,
            );
            if (minPowderNeeded != null) {
              final powderInBuildArea = minPowderNeeded.value;
              final refreshRatio = material.procedureAttributes.firstWhereOrNull(
                (r) => r.attribute == ProcedureAttribute.materialRefreshingRatio,
              );
              if (refreshRatio != null) {
                // FIX(#269): use the amount of this material in this file. C#
                // takes the first usage with this name, possibly of another file.
                final printObject = q.contains(CSharpQuirk.powderRefreshFirstUsage)
                    ? materialUsages.firstWhereOrNull((u) => u.attribute == material.name)
                    : currentUsages.first;
                if (printObject != null) {
                  final kg = Unit3d.kilogram.factor.toDouble();
                  final refreshedMaterial =
                      (powderInBuildArea - (printObject.value * material.factorLToKg / kg)) * refreshRatio.value / 100;
                  refreshed = refreshedMaterial / material.factorLToKg * kg;
                } else {
                  refreshed = 0;
                }
              }
            }
          }

          for (final add in c.procedureAdditions.where(
            (a) =>
                a.targetFamily == material.materialFamily && a.target == ProcedureAdditionTarget.material && a.enabled,
          )) {
            materialCosts.add(
              CalculationAttribute(
                linkedId: material.id,
                attribute: add.name,
                type: CalculationAttributeType.procedureSpecificAddition,
                target: CalculationAttributeTarget.file,
                value: add.calculateCosts(legacyCompatible: lastParameterOnly),
                fileId: file.id,
                fileName: file.fileName,
              ),
            );
          }
        }

        // FIX(#286): a package size of 0 gives no price instead of a division by zero.
        final packageInGram = material.packageSize * material.unit.factor.toDouble();
        final pricePerGram = packageInGram > 0 ? material.unitPrice / packageInGram : 0.0;

        // FIX(#268): price only the usages of the current material. C# prices
        // all usages of the file collected so far with the current material.
        final usagesToPrice = q.contains(CSharpQuirk.multiMaterialPricing)
            ? materialUsages.where((u) => u.fileId == file.id).toList()
            : currentUsages;
        for (final usage in usagesToPrice) {
          materialCosts.add(
            CalculationAttribute(
              linkedId: material.id,
              attribute: usage.item == CalculationAttributeItem.failRate ? '${material.name}_FailRate' : material.name,
              type: CalculationAttributeType.material,
              target: CalculationAttributeTarget.file,
              item: usage.item,
              value: usage.value * pricePerGram,
              fileId: usage.fileId,
              fileName: usage.fileName,
            ),
          );
        }
        if (refreshed > 0) {
          materialCosts.add(
            CalculationAttribute(
              linkedId: material.id,
              attribute: '${material.name} (Refreshed)',
              type: CalculationAttributeType.material,
              item: CalculationAttributeItem.powderRefresh,
              target: CalculationAttributeTarget.file,
              value: refreshed * pricePerGram,
              fileId: file.id,
              fileName: file.fileName,
            ),
          );
        }
      }

      final printer = info.printer;
      if (printer != null) {
        final rate = printer.hourlyMachineRate;
        final infoPrintTimes = linesByFileId
            ? printTimes.where((p) => p.fileId == file.id).toList()
            : printTimes.sublist(printTimesStart);
        for (final pt in infoPrintTimes) {
          if (rate != null) {
            final machineCosts = rate.machineHourRate * pt.value;
            if (machineCosts > 0) {
              printerCosts.add(
                CalculationAttribute(
                  linkedId: printer.id,
                  attribute: printer.name,
                  type: CalculationAttributeType.machine,
                  target: CalculationAttributeTarget.file,
                  item: pt.item,
                  value: machineCosts,
                  fileId: pt.fileId,
                  fileName: pt.fileName,
                ),
              );
            }
          }
          if (c.applyEnergyCost) {
            final consumption = ((pt.value * printer.powerConsumption) / 1000.0) / 100.0 * c.powerLevel;
            final totalEnergyCost = consumption * c.energyCostsPerkWh;
            if (totalEnergyCost > 0) {
              printerCosts.add(
                CalculationAttribute(
                  linkedId: printer.id,
                  attribute: printer.name,
                  type: CalculationAttributeType.energy,
                  target: CalculationAttributeTarget.file,
                  item: pt.item,
                  value: totalEnergyCost,
                  fileId: pt.fileId,
                  fileName: pt.fileName,
                ),
              );
            }
          }
        }
        if (c.applyProcedureSpecificAdditions) {
          final attributes = c.procedureAttributes
              .where((a) => a.family == printer.materialType && a.level == CalculationLevel.printer)
              .toList();
          for (final attribute in attributes) {
            for (final parameter in attribute.parameters) {
              final name = parameter.type.csharpName;
              if (attribute.perFile ||
                  printerCosts.firstWhereOrNull((a) => a.attribute == name && a.linkedId == printer.id) == null) {
                printerCosts.add(
                  CalculationAttribute(
                    linkedId: printer.id,
                    attribute: name,
                    type: CalculationAttributeType.procedureSpecificAddition,
                    target: CalculationAttributeTarget.file,
                    value: attribute.perPiece ? parameter.value * fileUsage.quantity : parameter.value,
                    fileId: file.id,
                    fileName: file.fileName,
                  ),
                );
              }
            }
          }
          for (final add in c.procedureAdditions.where(
            (a) => a.targetFamily == printer.materialType && a.target == ProcedureAdditionTarget.machine && a.enabled,
          )) {
            printerCosts.add(
              CalculationAttribute(
                linkedId: printer.id,
                attribute: add.name,
                type: CalculationAttributeType.procedureSpecificAddition,
                target: CalculationAttributeTarget.file,
                value: add.calculateCosts(legacyCompatible: lastParameterOnly),
                fileId: file.id,
                fileName: file.fileName,
              ),
            );
          }
        }
      }

      // Worksteps billed per piece
      for (final wsu in c.workstepUsages.where((w) => w.workstep?.calculationType == CalculationType.perPiece)) {
        final ws = wsu.workstep;
        if (ws == null) continue;
        costs.add(
          CalculationAttribute(
            linkedId: ws.id,
            attribute: ws.name,
            type: CalculationAttributeType.workstep,
            target: CalculationAttributeTarget.file,
            value: wsu.totalCosts * fileUsage.quantity,
            fileId: file.id,
            fileName: file.fileName,
          ),
        );
      }

      // Additional items linked to this file
      for (final item in c.additionalItems.where((u) => u.linkedToFile)) {
        final it = item.item;
        if (it == null || file.id != item.file?.id) continue;
        costs.add(
          CalculationAttribute(
            linkedId: item.id,
            attribute: it.name,
            type: CalculationAttributeType.additionalItem,
            target: CalculationAttributeTarget.file,
            value: it.pricePerPiece * item.quantity * fileUsage.quantity,
            fileId: file.id,
            fileName: file.fileName,
          ),
        );
      }
      // Items set on the print info
      for (final item in info.items) {
        final it = item.item;
        if (it == null) continue;
        costs.add(
          CalculationAttribute(
            linkedId: item.id,
            attribute: it.name,
            type: CalculationAttributeType.additionalItem,
            target: CalculationAttributeTarget.file,
            value: it.pricePerPiece * item.quantity * fileUsage.quantity,
            fileId: file.id,
            fileName: file.fileName,
          ),
        );
      }

      // Custom additions before the margin
      for (final entry in _groupByOrder(c, CustomAdditionCalculationType.beforeApplyingMargin)) {
        final costsSoFar = infoTotal();
        costs.add(
          CalculationAttribute(
            attribute: 'CustomAdditionPreMargin_Order${entry.key}',
            type: CalculationAttributeType.customAddition,
            target: CalculationAttributeTarget.file,
            value: entry.value * costsSoFar / 100.0,
            fileId: file.id,
            fileName: file.fileName,
          ),
        );
      }

      // Margin
      if (margin != null && !margin.skipForCalculation) {
        double costsSoFar = infoTotal();
        if (c.applyEnhancedMarginSettings) {
          double excluded = 0;
          if (c.excludePrinterCostsFromMarginCalculation) {
            excluded += infoTotal(CalculationAttributeType.machine);
          }
          if (c.excludeMaterialCostsFromMarginCalculation) {
            excluded += infoTotal(CalculationAttributeType.material);
          }
          if (c.excludeWorkstepsFromMarginCalculation) {
            excluded += infoTotal(CalculationAttributeType.workstep);
          }
          if (excluded > 0) costsSoFar -= excluded;
        }
        if (q.contains(CSharpQuirk.marginSkipRateValue)) {
          for (final r in c.rates.where((r) => r.skipForMargin && r.applyPerFile)) {
            costsSoFar -= r.value;
          }
        } else if (handlingFee != null && handlingFee.skipForMargin && handlingFee.applyPerFile) {
          // FIX(#270): exclude the handling fee cost of this file. C# subtracts
          // the value of every flagged rate, not the cost it produced.
          for (final a in linesByFileId ? costs : costs.sublist(costsStart)) {
            if (a.fileId == file.id && a.attribute == _handlingFee && a.type == CalculationAttributeType.fixCost) {
              costsSoFar -= a.value;
            }
          }
        }
        final marginValue = costsSoFar * margin.value / (margin.isPercentageValue ? 100.0 : 1.0);
        if (marginValue > 0) {
          costs.add(
            CalculationAttribute(
              attribute: 'Margin',
              type: CalculationAttributeType.margin,
              target: CalculationAttributeTarget.file,
              value: marginValue,
              fileId: file.id,
              fileName: file.fileName,
            ),
          );
        }
      }

      // Custom additions after the margin
      for (final entry in _groupByOrder(c, CustomAdditionCalculationType.afterApplyingMargin)) {
        final costsSoFar = infoTotal();
        if (costsSoFar > 0) {
          costs.add(
            CalculationAttribute(
              attribute: 'CustomAdditionPostMargin_Order${entry.key}',
              type: CalculationAttributeType.customAddition,
              target: CalculationAttributeTarget.file,
              value: entry.value * costsSoFar / 100.0,
              fileId: file.id,
              fileName: file.fileName,
            ),
          );
        }
      }

      // Tax per file
      if (tax != null && !tax.skipForCalculation) {
        final costsSoFar = infoTotal();
        final taxValue = costsSoFar * tax.value / (tax.isPercentageValue ? 100.0 : 1.0);
        if (taxValue > 0) {
          costs.add(
            CalculationAttribute(
              attribute: 'Tax',
              type: CalculationAttributeType.tax,
              target: CalculationAttributeTarget.file,
              value: taxValue,
              fileId: file.id,
              fileName: file.fileName,
            ),
          );
        }
      }
    }

    // Handling fee once per project
    if (handlingFee != null && handlingFee.value > 0 && !handlingFee.applyPerFile) {
      costs.add(
        CalculationAttribute(
          attribute: _handlingFee,
          type: CalculationAttributeType.fixCost,
          target: CalculationAttributeTarget.project,
          value: handlingFee.value,
        ),
      );
      // FIX(#281): respect `skipForCalculation` of the margin, as the per-file
      // margins do. C# added this margin even if the margin was skipped.
      if (!handlingFee.skipForMargin &&
          margin != null &&
          (!margin.skipForCalculation || q.contains(CSharpQuirk.projectFeeMarginIgnoresSkip))) {
        final marginValue = handlingFee.value * margin.value / (margin.isPercentageValue ? 100.0 : 1.0);
        if (marginValue > 0) {
          costs.add(
            CalculationAttribute(
              attribute: 'Margin',
              type: CalculationAttributeType.margin,
              target: CalculationAttributeTarget.project,
              value: marginValue,
            ),
          );
        }
      }
    }

    // Worksteps billed per job / hour
    for (final wsu in c.workstepUsages.where((w) => w.workstep?.calculationType != CalculationType.perPiece)) {
      final ws = wsu.workstep;
      if (ws == null) continue;
      costs.add(
        CalculationAttribute(
          linkedId: ws.id,
          attribute: ws.name,
          type: CalculationAttributeType.workstep,
          target: CalculationAttributeTarget.project,
          value: wsu.totalCosts,
        ),
      );
    }

    // Additional items not linked to a file
    for (final item in c.additionalItems.where((u) => !u.linkedToFile)) {
      final it = item.item;
      if (it == null) continue;
      costs.add(
        CalculationAttribute(
          linkedId: item.id,
          attribute: it.name,
          type: CalculationAttributeType.additionalItem,
          target: CalculationAttributeTarget.project,
          value: it.pricePerPiece * item.quantity,
        ),
      );
    }

    if (c.applyProcedureSpecificAdditions) {
      for (final add in c.procedureAdditions.where(
        (a) => a.targetFamily == c.procedure && a.target == ProcedureAdditionTarget.general && a.enabled,
      )) {
        costs.add(
          CalculationAttribute(
            attribute: add.name,
            type: CalculationAttributeType.procedureSpecificAddition,
            target: CalculationAttributeTarget.project,
            value: add.calculateCosts(legacyCompatible: lastParameterOnly),
          ),
        );
      }
    }

    // Margin on the project-level costs, if enabled (#302)
    if (c.applyMarginToProjectCosts && margin != null && !margin.skipForCalculation) {
      final excludeWorksteps = c.applyEnhancedMarginSettings && c.excludeWorkstepsFromMarginCalculation;
      double projectCosts = 0;
      for (final a in costs.where(
        (a) =>
            a.fileId == emptyId &&
            a.target == CalculationAttributeTarget.project &&
            (a.type == CalculationAttributeType.additionalItem ||
                a.type == CalculationAttributeType.procedureSpecificAddition ||
                (a.type == CalculationAttributeType.workstep && !excludeWorksteps)),
      )) {
        projectCosts += a.value;
      }
      final marginValue = projectCosts * margin.value / (margin.isPercentageValue ? 100.0 : 1.0);
      if (marginValue > 0) {
        costs.add(
          CalculationAttribute(
            attribute: 'Margin',
            type: CalculationAttributeType.margin,
            target: CalculationAttributeTarget.project,
            value: marginValue,
          ),
        );
      }
    }

    // Tax on the costs that are not linked to a file
    if (tax != null && !tax.skipForCalculation) {
      double costsSoFar = 0;
      for (final a in costs.where((a) => a.fileId == emptyId)) {
        costsSoFar += a.value;
      }
      final taxValue = costsSoFar * tax.value / (tax.isPercentageValue ? 100.0 : 1.0);
      if (taxValue > 0) {
        costs.add(
          CalculationAttribute(
            attribute: 'Tax',
            type: CalculationAttributeType.tax,
            target: CalculationAttributeTarget.project,
            value: taxValue,
          ),
        );
      }
    }

    var totalQuantity = 0;
    double totalVolume = 0;
    for (final info in c.printInfos) {
      totalQuantity += info.fileUsage?.quantity ?? 0;
      totalVolume += info.fileUsage?.file?.volume ?? 0;
    }

    return CalculationResult(
      printTimes: List.unmodifiable(printTimes),
      materialUsages: List.unmodifiable(materialUsages),
      overallMaterialCosts: List.unmodifiable(materialCosts),
      overallPrinterCosts: List.unmodifiable(printerCosts),
      costs: List.unmodifiable(costs),
      totalQuantity: totalQuantity,
      totalVolume: totalVolume,
    );
  }

  /// Sums the percentages per order, ascending by order (C# `SortedDictionary`).
  static List<MapEntry<int, double>> _groupByOrder(Calculation3d c, CustomAdditionCalculationType type) {
    final map = <int, double>{};
    for (final ca in c.customAdditions.where((a) => a.calculationType == type)) {
      map[ca.order] = (map[ca.order] ?? 0) + ca.percentage;
    }
    final keys = map.keys.toList()..sort();
    return [for (final k in keys) MapEntry(k, map[k]!)];
  }
}

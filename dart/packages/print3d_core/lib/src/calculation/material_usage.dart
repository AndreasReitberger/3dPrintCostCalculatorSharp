import '../models/file.dart';
import '../models/material.dart';
import 'calculation.dart';

/// Weight in g of one piece of [file] in [material]: its volume times the
/// density, else its weight. A file without both needs no material (the C#
/// default weight is -1 g). The basis of the material usage in
/// `CostCalculator`.
double fileMaterialWeight(File3d file, Material3d material) {
  final fileWeight = file.weight;
  if (file.volume > 0) return file.volume * material.density;
  if (fileWeight != null && fileWeight.weight > 0) {
    return fileWeight.weight * fileWeight.unit.factor.toDouble();
  }
  return 0;
}

/// The material [c] needs, in g per material id: every piece of every file
/// times its share of the material, without fail rate or procedure
/// additions. Equals the plain usage lines of `CalculationResult.materialUsages`.
Map<String, double> materialUsage(Calculation3d c) {
  final usage = <String, double>{};
  for (final info in c.printInfos) {
    final fileUsage = info.fileUsage;
    final file = fileUsage?.file;
    if (fileUsage == null || file == null) continue;
    for (final m in info.materials) {
      final material = m.material;
      if (material == null) continue;
      final used = fileMaterialWeight(file, material) * fileUsage.quantity * m.percentageValue;
      usage[material.id] = (usage[material.id] ?? 0) + used;
    }
  }
  return usage;
}

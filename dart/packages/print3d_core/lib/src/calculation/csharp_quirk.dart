/// Errors of the C# library (version 2.0.0) that [CostCalculator] can reproduce.
///
/// Each value names the issue in the C# repository that fixes it there. Pass a
/// set of quirks to `CostCalculator.calculate` to reproduce exactly these
/// errors, for example to match a C# library version that still has them.
library;

import 'cost_calculator.dart';

enum CSharpQuirk {
  /// #268: every material of a file also prices the usages of the materials
  /// handled before it.
  multiMaterialPricing,

  /// #269: the powder refresh uses the first usage with the material name,
  /// possibly of another file.
  powderRefreshFirstUsage,

  /// #280: print infos with the same file select their lines by file id, so a
  /// later print info also prices and adds a margin on the lines of the
  /// print infos before it.
  sameFileInSeveralPrintInfos,

  /// #270: the margin base subtracts the value of every rate flagged
  /// `skipForMargin` and `applyPerFile`, not the cost it produced.
  marginSkipRateValue,

  /// #271: procedure additions only keep the cost of their last parameter.
  procedureAdditionLastParameter,

  /// #281: the margin on a handling fee applied once per project ignores
  /// `skipForCalculation` of the margin.
  projectFeeMarginIgnoresSkip,
}

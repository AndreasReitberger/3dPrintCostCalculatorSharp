/// Domain models and cost calculation of the 3D Print Cost Calculator.
///
/// Port of the C# library `3dPrintCalculatorLibrary.Core`. Start with
/// [Calculation3d] and [CostCalculator.calculate].
library;

export 'src/calculation/calculation.dart';
export 'src/calculation/calculation_result.dart';
export 'src/calculation/cost_calculator.dart';
export 'src/calculation/csharp_quirk.dart';
export 'src/calculation/material_usage.dart';
export 'src/calculation/profile.dart';
export 'src/enums.dart';
export 'src/json.dart' show emptyId, newId, roundHalfEven;
export 'src/models/additions.dart';
export 'src/models/calculation_attribute.dart';
export 'src/models/customer.dart';
export 'src/models/file.dart';
export 'src/models/item.dart';
export 'src/models/maintenance.dart';
export 'src/models/manufacturer.dart';
export 'src/models/material.dart';
export 'src/models/print_info.dart';
export 'src/models/printer.dart';
export 'src/models/storage.dart';
export 'src/models/workstep.dart';

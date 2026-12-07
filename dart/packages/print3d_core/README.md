# print3d_core

Domain models and the cost calculation of the 3D Print Cost Calculator, ported
from the C# library `3dPrintCalculatorLibrary.Core`. Pure Dart, no Flutter
dependency.

## Usage

```dart
import 'package:print3d_core/print3d_core.dart';

final calculation = Calculation3d(
  id: newId(),
  rates: const [
    CalculationAttribute(type: CalculationAttributeType.margin, value: 10, isPercentageValue: true),
    CalculationAttribute(type: CalculationAttributeType.tax, value: 19, isPercentageValue: true),
  ],
  printInfos: [
    Print3dInfo(
      id: newId(),
      fileUsage: File3dUsage(id: newId(), file: File3d(id: newId(), fileName: 'part.gcode', volume: 10, printTime: 2)),
      printer: Printer3d(id: newId(), model: 'MK4', hourlyMachineRate: HourlyMachineRate(id: newId(), fixMachineHourRate: 1.5)),
      materials: [Material3dUsage(id: newId(), material: Material3d(id: newId(), name: 'PLA', density: 1.25, unitPrice: 25))],
    ),
  ],
);

final result = CostCalculator.calculate(calculation);
print(result.totalCosts); // 4.3360625
```

`Calculation3d` corresponds to `Calculation3dEnhanced` in C# (multiple files,
printers and materials per calculation). Models are immutable and have
`fromJson` / `toJson` (camelCase keys, enum names) and `copyWith`.

## Parity with the C# library

The calculation keeps the exact order of operations of the C# code, so both
produce identical numbers. This is checked by a parity test:

1. `tool/generate_scenarios.dart` writes `test/parity/scenarios.json`
   (hand written scenarios for every branch plus 60 seeded random ones).
2. `tools/ParityVectors` (C#, repository root) runs these scenarios through
   `3dPrintCalculatorLibrary.Core` and writes `test/parity/expected.json`.
3. `test/parity_test.dart` compares every cost line and total.

To update the vectors after a change to either library:

```sh
cd dart/packages/print3d_core
dart run tool/generate_scenarios.dart
cd ../../../tools/ParityVectors
dotnet run -c Release -- ../../dart/packages/print3d_core/test/parity/scenarios.json ../../dart/packages/print3d_core/test/parity/expected.json
cd ../../dart/packages/print3d_core && dart test
```

GitHub Actions (`.github/workflows/dart-print3d-core.yml`) regenerates the
vectors from the C# library on every change and fails if the Dart results
differ or the committed vectors are outdated.

### Corrected C# errors and legacy mode

`CostCalculator.calculate()` corrects four errors of the C# library (2.0.0).
Each is marked with `FIX(#n)` in the code and tracked as an issue for the C#
library:

| Issue | Error in C# | Dart |
| --- | --- | --- |
| [#268](https://github.com/AndreasReitberger/3dPrintCostCalculatorSharp/issues/268) | Files with several materials are over-priced: each further material re-prices all usages of the file. | Each usage is priced once with its own material. |
| [#269](https://github.com/AndreasReitberger/3dPrintCostCalculatorSharp/issues/269) | The powder refresh uses the printed amount of the first file with that material. | Uses the amount printed in the same file. |
| [#270](https://github.com/AndreasReitberger/3dPrintCostCalculatorSharp/issues/270) | Rates with `skipForMargin` and `applyPerFile` subtract the rate value, not the cost, from the margin base. | Subtracts the handling fee cost of the file. |
| [#271](https://github.com/AndreasReitberger/3dPrintCostCalculatorSharp/issues/271) | `ProcedureAddition.CalculateCosts()` only keeps the last parameter. | Sums all parameters. |

`CostCalculator.calculate(calc, legacyCompatible: true)` reproduces the C#
2.0.0 results exactly. The Flutter app can use it to compare with totals
stored by the MAUI app. `quirks: {CSharpQuirk.…}` reproduces single errors.

The parity test reproduces only the errors the C# library still has
(`_csharpQuirks` in `test/parity_test.dart`). Each C# fix removes its entry
and regenerates `expected.json`.

## Not yet ported

Customers, storage, G-code models, slicer configuration, material colours and
types, calculation profiles. They follow with the Flutter app phases.

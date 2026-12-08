## Unreleased

- Customer models `Customer3d`, `Address`, `ContactPerson`, `Email` and
  `PhoneNumber` (#304). They also read the PascalCase JSON of the C# library;
  `externalIds` holds ids in other systems (e.g. Lexware Office).
- `CSharpQuirk` and `CostCalculator.calculate(quirks: …)` reproduce single
  C# errors. The parity test follows the C# fixes one by one.

## 0.1.0

- Initial port of the models and the `Calculation3dEnhanced` cost calculation
  from `3dPrintCalculatorLibrary.Core`, with parity tests against the C# library.
- Corrects four errors of the C# calculation (C# issues #268 to #271).
- `legacyCompatible: true` reproduces the C# results exactly.

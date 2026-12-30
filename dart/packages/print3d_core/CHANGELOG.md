## Unreleased

- A file without a volume and with a weight of 0 or less (the C# default is
  -1 g) needs no material instead of a negative amount (#328).
- Calculation profiles: `Calculation3dProfile` (reads the PascalCase JSON of
  the C# library too) and `applyProfile`, which sets rates, fail rate,
  energy, margin options, worksteps and the procedure specific costs of
  filament, resin and powder printing (#306). Unlike the MAUI app, filter
  costs no longer depend on the glove price, and curing and multi material
  costs are applied. Parity scenarios `profile_*` check the result against C#.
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

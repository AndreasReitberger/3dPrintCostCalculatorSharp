# print3d_legacy

Reads the data of the Xamarin.Forms version of the 3D Print Cost Calculator
(store apps `com.andreasreitberger.x3dpcc` / `com.andreasreitberger.3dpcc`,
models of `3dPrintCalculatorLibrary` 1.2.3) into
[`print3d_core`](../print3d_core) models, so the Flutter app can take it over.

```dart
final data = readLegacyBackup(await File('Backup.json').readAsBytes());
for (final c in data.calculations) {
  print('${c.name}: ${CostCalculator.calculate(c).totalCosts}');
}
```

- `readLegacyBackup`: the backup file of the app (`SettingsInfo`, Newtonsoft
  JSON with PascalCase keys and enums as numbers).
- `readLegacyPreferences`: the Xamarin.Essentials `Preferences` of the
  installed app (lists as JSON strings, `calculator_printers`, ...).
- Old calculations keep files, printers and materials side by side. Each
  file becomes a print info with the selected printer and material, as the
  app calculated it; the recalculated totals match the stored ones.
- Ids are kept; ids the old data lacks are derived (UUID v5), so importing
  the same data twice gives no duplicates.
- `LegacySettings`: language, currency, rates, project name format, company
  data (logo only from `Preferences`) and the procedure costs as
  `Calculation3dProfile`. Tokens of LexOffice and sevDesk are not read.

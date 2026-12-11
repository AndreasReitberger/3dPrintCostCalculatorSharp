## Unreleased

- Printer build volume: converted from cm (Xamarin app) to mm; the old
  default `1 × 1 × 1` is imported as `0 × 0 × 0` (not set).
- First version: `readLegacyBackup` (backup JSON of the Xamarin app) and
  `readLegacyPreferences` (its `Preferences`) into `print3d_core` models,
  with `LegacySettings` (rates, project names, company data, procedure costs
  as calculation profile).

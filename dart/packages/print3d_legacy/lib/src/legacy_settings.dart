import 'dart:typed_data';

import 'package:meta/meta.dart';
import 'package:print3d_core/print3d_core.dart';

import 'legacy_json.dart';

/// Company data of the Xamarin app, used on exported quotes.
@immutable
class LegacyCompany {
  const LegacyCompany({
    this.name = '',
    this.address = '',
    this.zip = '',
    this.city = '',
    this.vat = '',
    this.phone = '',
    this.fax = '',
    this.email = '',
    this.website = '',
    this.logo,
  });

  final String name;

  /// Street and number.
  final String address;
  final String zip;
  final String city;
  final String vat;
  final String phone;
  final String fax;
  final String email;
  final String website;

  /// The logo image (PNG or JPEG), `null` without logo. Only the
  /// `Preferences` of the app contain it, not the backup file.
  final Uint8List? logo;

  bool get isEmpty =>
      [name, address, zip, city, vat, phone, fax, email, website].every((s) => s.trim().isEmpty) && logo == null;
}

/// The settings of the Xamarin app that still make sense in the new app.
/// A value is `null` when the data does not contain it.
@immutable
class LegacySettings {
  const LegacySettings({
    this.cultureCode,
    this.currencyCulture,
    this.applyTaxes,
    this.taxRate,
    this.margin,
    this.handlingFee,
    this.applyEnergyCosts,
    this.energyPrice,
    this.powerLevel,
    this.failRate,
    this.defaultProjectName,
    this.projectNameFormat,
    this.addIncrementalNumber,
    this.addTimeStamp,
    this.incrementalNumber,
    this.useDeviceTheme,
    this.useDarkTheme,
    this.company = const LegacyCompany(),
    this.profile,
  });

  /// The language and number format, e.g. `de-DE`.
  final String? cultureCode;

  /// The culture whose currency the user chose instead of the one of
  /// [cultureCode], e.g. `de-CH` for Swiss francs.
  final String? currencyCulture;

  final bool? applyTaxes;

  /// Percent, e.g. 19.
  final double? taxRate;

  /// Percent.
  final double? margin;
  final double? handlingFee;
  final bool? applyEnergyCosts;

  /// Price per kWh.
  final double? energyPrice;

  /// Percent of the printer's power consumption.
  final double? powerLevel;

  /// Percent.
  final double? failRate;

  /// The default name of new calculations.
  final String? defaultProjectName;

  /// Format of project names with the placeholders `{name}`, `{id}` and
  /// `{timestamp}`.
  final String? projectNameFormat;
  final bool? addIncrementalNumber;
  final bool? addTimeStamp;

  /// The next number for project names.
  final int? incrementalNumber;
  final bool? useDeviceTheme;
  final bool? useDarkTheme;
  final LegacyCompany company;

  /// The calculator settings (rates and the procedure specific costs of
  /// filament and resin printing) as calculation profile.
  final Calculation3dProfile? profile;

  /// Reads the settings from the property names of the backup file
  /// (`AppSettings` of `SettingsInfo`, e.g. `Calculator_Margin`).
  factory LegacySettings.fromBackup(LegacyJson s, {Uint8List? logo}) {
    String? str(String key) => s[key] is String ? s.str(key) : null;
    double? dbl(String key) => s[key] is num || s[key] is String ? s.dbl(key) : null;
    bool? flag(String key) => s[key] is bool ? s.flag(key) : null;
    String text(String key) => s.str(key).trim();

    final overwriteCurrency = flag('Calculator_OverwriteCurrencySymbol') ?? false;
    final currencyCulture = str('Calculator_OverwriteCurrencyCulture')?.trim();
    final hasProfileValues = s.keys.any((k) => k.startsWith('Calculator_') || k.startsWith('Calculation_'));
    return LegacySettings(
      cultureCode: str('Localization_CultureCode')?.trim(),
      currencyCulture: overwriteCurrency && (currencyCulture?.isNotEmpty ?? false) ? currencyCulture : null,
      applyTaxes: flag('Calculator_ApplyTaxes'),
      taxRate: dbl('Calculator_TaxRate'),
      margin: dbl('Calculator_Margin'),
      handlingFee: dbl('Calculator_HandlingFee'),
      applyEnergyCosts: flag('Calculator_ApplyEnergyCosts'),
      energyPrice: dbl('Calculator_EnergyPrice'),
      powerLevel: dbl('Calculator_PowerLevel'),
      failRate: dbl('Calculator_FailRate'),
      defaultProjectName: str('Calculator_DefaultPrintJobName'),
      projectNameFormat: str('Calculator_ProjectNameFormat'),
      addIncrementalNumber: flag('Calculator_AddIncrementalNumber'),
      addTimeStamp: flag('Calculator_AddTimeStamp'),
      incrementalNumber: s[('Calculator_IncrementalNumber')] == null ? null : s.integer('Calculator_IncrementalNumber'),
      useDeviceTheme: flag('Theme_UseDeviceDefaultSettings'),
      useDarkTheme: flag('Theme_UseDarkTheme'),
      company: LegacyCompany(
        name: text('Calculator_Export_CompanyName'),
        address: text('Calculator_Export_CompanyAddress'),
        zip: text('Calculator_Export_CompanyZipCode'),
        city: text('Calculator_Export_CompanyCity'),
        vat: text('Calculator_Export_CompanyVAT'),
        phone: text('Calculator_Export_CompanyPhone'),
        fax: text('Calculator_Export_CompanyFax'),
        email: text('Calculator_Export_CompanyMail'),
        website: text('Calculator_Export_CompanyWebsite'),
        logo: logo == null || logo.isEmpty ? null : logo,
      ),
      profile: hasProfileValues ? _profile(s) : null,
    );
  }

  /// Id of the profile made from the settings, the same on every import.
  static final profileId = derivedId(['profile', 'xamarin-settings']);

  static Calculation3dProfile _profile(LegacyJson s) {
    double d(String key) => s.dbl(key);
    bool b(String key) => s.flag(key);
    return Calculation3dProfile(
      id: profileId,
      name: 'Xamarin',
      failRate: d('Calculator_FailRate'),
      applyTaxRate: b('Calculator_ApplyTaxes'),
      taxRate: d('Calculator_TaxRate'),
      marginRate: d('Calculator_Margin'),
      handlingsFee: d('Calculator_HandlingFee'),
      applyEnergyCost: b('Calculator_ApplyEnergyCosts'),
      powerLevel: d('Calculator_PowerLevel'),
      energyCostsPerkWh: d('Calculator_EnergyPrice'),
      applyProcedureSpecificAdditions: b('Calculator_ApplyProcedureSpecificAdditions'),
      applyNozzleWearCosts: b('Calculation_Filament_ApplyNozzleWearCosts'),
      nozzleReplacementCosts: d('Calculation_Filament_NozzleReplacementCosts'),
      nozzleWearFactorPerPrintJob: d('Calculation_Filament_NozzleWearFactorPerPrintJob'),
      applyPrintSheetWearCosts: b('Calculation_Filament_ApplyPrintSheetWearCosts'),
      printSheetReplacementCosts: d('Calculation_Filament_PrintSheetReplacementCosts'),
      printSheetWearFactorPerPrintJob: d('Calculation_Filament_PrintSheetWearFactorPerPrintJob'),
      applyResinGlovesCosts: b('Calculation_Resin_ApplyGlovesCosts'),
      glovesPerPrintJob: d('Calculation_Resin_GlovesPerPrintJob'),
      glovesInPackage: d('Calculation_Resin_GlovesInPackage'),
      glovesPackagePrice: d('Calculation_Resin_GlovesPackagePrice'),
      applyResinFilterCosts: b('Calculation_Resin_ApplyFilterCosts'),
      filtersPerPrintJob: d('Calculation_Resin_FiltersPerPrintJob'),
      filtersInPackage: d('Calculation_Resin_FiltersInPackage'),
      filtersPackagePrice: d('Calculation_Resin_FiltersPackagePrice'),
      applyResinWashingCosts: b('Calculation_Resin_ApplyWashingCosts'),
      isopropanolContainerContent: d('Calculation_Resin_IsopropanolContainerContent'),
      isopropanolContainerPrice: d('Calculation_Resin_IsopropanolContainerPrice'),
      isopropanolPerPrintJob: d('Calculation_Resin_IsopropanolPerPrintJob'),
      applyResinCuringCosts: b('Calculation_Resin_ApplyCuringCosts'),
      curingCostsPerHour: d('Calculation_Resin_CuringCostsPerHour'),
      curingDurationInMintues: d('Calculation_Resin_CuringDurationInMinutes'),
      applySLSRefreshing: b('Calculation_Powder_ApplyRefreshing'),
    );
  }
}

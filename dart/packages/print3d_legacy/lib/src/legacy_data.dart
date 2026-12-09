import 'dart:convert';
import 'dart:typed_data';

import 'package:meta/meta.dart';
import 'package:print3d_core/print3d_core.dart';

import 'legacy_json.dart';
import 'legacy_models.dart';
import 'legacy_settings.dart';

/// The data of the Xamarin app, as `print3d_core` models.
@immutable
class LegacyData {
  const LegacyData({
    this.manufacturers = const [],
    this.hourlyMachineRates = const [],
    this.printers = const [],
    this.materials = const [],
    this.worksteps = const [],
    this.customers = const [],
    this.calculations = const [],
    this.settings = const LegacySettings(),
    this.warnings = const [],
  });

  /// All manufacturers: the list of the app plus the ones only embedded in
  /// printers and materials.
  final List<Manufacturer> manufacturers;

  /// All machine rates: the list of the app plus the ones only embedded in
  /// printers.
  final List<HourlyMachineRate> hourlyMachineRates;
  final List<Printer3d> printers;
  final List<Material3d> materials;
  final List<Workstep> worksteps;
  final List<Customer3d> customers;
  final List<Calculation3d> calculations;
  final LegacySettings settings;

  /// What could not be read or was left out, in English, for logs.
  final List<String> warnings;

  bool get isEmpty =>
      manufacturers.isEmpty &&
      hourlyMachineRates.isEmpty &&
      printers.isEmpty &&
      materials.isEmpty &&
      worksteps.isEmpty &&
      customers.isEmpty &&
      calculations.isEmpty;

  /// The number of entries (without settings).
  int get count =>
      manufacturers.length +
      hourlyMachineRates.length +
      printers.length +
      materials.length +
      worksteps.length +
      customers.length +
      calculations.length;
}

/// Whether [json] looks like a backup file of the Xamarin app.
bool isLegacyBackup(Object? json) =>
    json is Map<String, Object?> &&
    json['AppSettings'] is Map<String, Object?> &&
    (json.containsKey('Printers') || json.containsKey('Calculations'));

/// Reads a backup file of the Xamarin app (`SettingsInfo`): the JSON text,
/// its bytes (with or without byte order mark) or the decoded map.
///
/// Throws [FormatException] when it is not such a backup.
LegacyData readLegacyBackup(Object source) {
  final Object? json = switch (source) {
    final String text => jsonDecode(_withoutBom(text)),
    final List<int> bytes => jsonDecode(_withoutBom(utf8.decode(bytes, allowMalformed: true))),
    final Map<String, Object?> map => map,
    _ => throw ArgumentError.value(source, 'source', 'Expected JSON text, bytes or a map'),
  };
  if (!isLegacyBackup(json)) {
    throw const FormatException('Not a backup of the Xamarin app');
  }
  final backup = json! as LegacyJson;
  final settings = backup['AppSettings']! as LegacyJson;
  // Older versions keep the lists in the settings as well.
  List<LegacyJson> list(String key) {
    final top = backup.objects(key);
    return top.isNotEmpty ? top : settings.objects(key);
  }

  return _read(
    manufacturers: list('Manufacturers'),
    rates: list('HourlyMachineRates'),
    printers: list('Printers'),
    materials: list('Materials'),
    worksteps: list('Worksteps'),
    customers: list('Customers'),
    calculations: list('Calculations'),
    settings: LegacySettings.fromBackup(settings),
  );
}

/// The `Preferences` keys of the lists of the Xamarin app.
abstract final class LegacyPreferenceKeys {
  static const printers = 'calculator_printers';
  static const materials = 'calculator_materials';
  static const manufacturers = 'calculator_manufacturers';
  static const hourlyMachineRates = 'calculator_machinehourrates';
  static const worksteps = 'calculator_worksteps';
  static const customers = 'calculator_customers';
  static const calculations = 'calculator_calculations';
  static const companyLogo = 'calculator_export_company_logo_data';

  static const lists = [printers, materials, manufacturers, hourlyMachineRates, worksteps, customers, calculations];
}

/// The settings of the backup file (`AppSettings`) by their `Preferences`
/// key, as `SettingsApp` of the Xamarin app stores them.
const _settingKeys = {
  'Localization_CultureCode': 'localization_culture_code',
  'Calculator_OverwriteCurrencySymbol': 'calculator_overwrite_currency',
  'Calculator_OverwriteCurrencyCulture': 'calculator_overwrite_currency_culture',
  'Calculator_Margin': 'calculator_margin',
  'Calculator_TaxRate': 'calculator_taxrate',
  'Calculator_EnergyPrice': 'calculator_energy_price',
  'Calculator_FailRate': 'calculator_failrate',
  'Calculator_PowerLevel': 'calculator_powerlevel',
  'Calculator_HandlingFee': 'calculator_handlingfee',
  'Calculator_ApplyTaxes': 'calculator_apply_taxes',
  'Calculator_ApplyEnergyCosts': 'calculator_apply_energy_costs',
  'Calculator_ApplyProcedureSpecificAdditions': 'calculator_apply_procedure_specific_additions',
  'Calculator_DefaultPrintJobName': 'calculator_printjobname',
  'Calculator_ProjectNameFormat': 'calculator_project_name_format',
  'Calculator_AddIncrementalNumber': 'calculator_add_increment_number',
  'Calculator_AddTimeStamp': 'calculator_add_timestamp',
  'Calculator_IncrementalNumber': 'calculator_increment_number',
  'Calculator_Export_CompanyName': 'calculator_export_company_name',
  'Calculator_Export_CompanyAddress': 'calculator_export_company_address',
  'Calculator_Export_CompanyCity': 'calculator_export_company_city',
  'Calculator_Export_CompanyZipCode': 'calculator_export_company_zip',
  'Calculator_Export_CompanyVAT': 'calculator_export_company_vat',
  'Calculator_Export_CompanyPhone': 'calculator_export_company_phone',
  'Calculator_Export_CompanyFax': 'calculator_export_company_fax',
  'Calculator_Export_CompanyMail': 'calculator_export_company_mail',
  'Calculator_Export_CompanyWebsite': 'calculator_export_company_web',
  'Calculation_Filament_ApplyNozzleWearCosts': 'calculator_filament_apply_nozzle_wear_cost',
  'Calculation_Filament_NozzleReplacementCosts': 'calculator_filament_nozzle_replacement_cost',
  'Calculation_Filament_NozzleWearFactorPerPrintJob': 'calculator_filament_nozzle_wear_factor',
  'Calculation_Filament_ApplyPrintSheetWearCosts': 'calculator_filament_apply_printsheet_wear_cost',
  'Calculation_Filament_PrintSheetReplacementCosts': 'calculator_filament_printsheet_replacement_cost',
  'Calculation_Filament_PrintSheetWearFactorPerPrintJob': 'calculator_filament_printsheet_wear_factor',
  'Calculation_Resin_ApplyGlovesCosts': 'calculator_resin_apply_gloves_cost',
  'Calculation_Resin_GlovesPerPrintJob': 'calculator_resin_gloves_per_printjob',
  'Calculation_Resin_GlovesInPackage': 'calculator_resin_gloves_in_package',
  'Calculation_Resin_GlovesPackagePrice': 'calculator_resin_gloves_package_price',
  'Calculation_Resin_ApplyFilterCosts': 'calculator_resin_apply_filter_costs',
  'Calculation_Resin_FiltersPerPrintJob': 'calculator_resin_filters_per_printjob',
  'Calculation_Resin_FiltersInPackage': 'calculator_resin_filters_in_package',
  'Calculation_Resin_FiltersPackagePrice': 'calculator_resin_filters_package_price',
  'Calculation_Resin_ApplyWashingCosts': 'calculator_resin_apply_washing_costs',
  'Calculation_Resin_IsopropanolContainerContent': 'calculator_resin_isopropanol_content',
  'Calculation_Resin_IsopropanolContainerPrice': 'calculator_resin_isopropanol_container_price',
  'Calculation_Resin_IsopropanolPerPrintJob': 'calculator_resin_isopropanol_per_printjob',
  'Calculation_Resin_ApplyCuringCosts': 'calculator_resin_apply_curing_costs',
  'Calculation_Resin_CuringDurationInMinutes': 'calculator_resin_curing_duration',
  'Calculation_Resin_CuringCostsPerHour': 'calculator_resin_curing_costs',
  'Calculation_Powder_ApplyRefreshing': 'calculator_powder_apply_refreshing',
  'Theme_UseDeviceDefaultSettings': 'theme_device_default_settings',
  'Theme_UseDarkTheme': 'theme_darkmode',
};

/// Whether [preferences] contain data of the Xamarin app.
bool hasLegacyPreferences(Map<String, Object?> preferences) =>
    LegacyPreferenceKeys.lists.any((k) => preferences[k] is String && (preferences[k]! as String).length > 2);

/// Reads the `Preferences` of the Xamarin app (Android SharedPreferences
/// `<package>.xamarinessentials`, iOS `NSUserDefaults`): the lists are JSON
/// strings, numbers may be stored as text.
LegacyData readLegacyPreferences(Map<String, Object?> preferences) {
  final warnings = <String>[];
  List<LegacyJson> list(String key) {
    final value = preferences[key];
    if (value is! String || value.isEmpty) return const [];
    try {
      final decoded = jsonDecode(value);
      return decoded is List<Object?>
          ? [
              for (final e in decoded)
                if (e is LegacyJson) e,
            ]
          : const [];
    } on FormatException {
      warnings.add('$key: not readable');
      return const [];
    }
  }

  Uint8List? logo;
  if (preferences[LegacyPreferenceKeys.companyLogo] case final String data when data.length > 2) {
    try {
      logo = switch (jsonDecode(data)) {
        final String base64 => base64Decode(base64),
        final List<Object?> bytes => Uint8List.fromList([
          for (final b in bytes)
            if (b is int) b,
        ]),
        _ => null,
      };
    } on FormatException {
      warnings.add('company logo: not readable');
    }
  }

  final data = _read(
    manufacturers: list(LegacyPreferenceKeys.manufacturers),
    rates: list(LegacyPreferenceKeys.hourlyMachineRates),
    printers: list(LegacyPreferenceKeys.printers),
    materials: list(LegacyPreferenceKeys.materials),
    worksteps: list(LegacyPreferenceKeys.worksteps),
    customers: list(LegacyPreferenceKeys.customers),
    calculations: list(LegacyPreferenceKeys.calculations),
    settings: LegacySettings.fromBackup({
      for (final e in _settingKeys.entries)
        if (preferences.containsKey(e.value)) e.key: _setting(preferences[e.value]),
    }, logo: logo),
  );
  return LegacyData(
    manufacturers: data.manufacturers,
    hourlyMachineRates: data.hourlyMachineRates,
    printers: data.printers,
    materials: data.materials,
    worksteps: data.worksteps,
    customers: data.customers,
    calculations: data.calculations,
    settings: data.settings,
    warnings: [...warnings, ...data.warnings],
  );
}

/// Android stores doubles as text and booleans as `true`/`false`.
Object? _setting(Object? value) => switch (value) {
  'true' || 'True' => true,
  'false' || 'False' => false,
  _ => value,
};

LegacyData _read({
  required List<LegacyJson> manufacturers,
  required List<LegacyJson> rates,
  required List<LegacyJson> printers,
  required List<LegacyJson> materials,
  required List<LegacyJson> worksteps,
  required List<LegacyJson> customers,
  required List<LegacyJson> calculations,
  required LegacySettings settings,
}) {
  final warnings = <String>[];
  List<T> each<T>(String what, List<LegacyJson> source, T Function(LegacyJson) read) => [
    for (final (i, j) in source.indexed)
      ?_tryRead(() => read(j), (e) => warnings.add('$what ${i + 1} (${j.str('Name', j.str('Model'))}): $e')),
  ];

  final rateList = each('machine rate', rates, LegacyModels.machineRate);
  final rateById = {for (final r in rateList) r.id: r};
  final printerList = each('printer', printers, (j) => LegacyModels.printer(j, rates: rateById));
  final materialList = each('material', materials, LegacyModels.material);

  // Manufacturers and rates that only exist embedded in another object.
  final manufacturerById = <String, Manufacturer>{
    for (final m in each('manufacturer', manufacturers, LegacyModels.manufacturer)) m.id: m,
  };
  for (final m in [...printerList.map((p) => p.manufacturer), ...materialList.map((m) => m.manufacturer)].nonNulls) {
    manufacturerById.putIfAbsent(m.id, () => m);
  }
  for (final p in printerList) {
    if (p.hourlyMachineRate case final rate?) rateById.putIfAbsent(rate.id, () => rate);
  }

  return LegacyData(
    manufacturers: [...manufacturerById.values],
    hourlyMachineRates: [...rateById.values],
    printers: printerList,
    materials: materialList,
    worksteps: each('workstep', worksteps, LegacyModels.workstep),
    customers: each('customer', customers, LegacyModels.customer),
    calculations: each('calculation', calculations, (j) => LegacyModels.calculation(j, warnings: warnings)),
    settings: settings,
    warnings: warnings,
  );
}

T? _tryRead<T>(T Function() read, void Function(Object error) onError) {
  try {
    return read();
  } on Object catch (e) {
    onError(e);
    return null;
  }
}

String _withoutBom(String text) => text.startsWith('﻿') ? text.substring(1) : text;

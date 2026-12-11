import 'dart:convert';
import 'dart:io';

import 'package:print3d_core/print3d_core.dart';
import 'package:print3d_legacy/print3d_legacy.dart';
import 'package:test/test.dart';

/// An anonymized backup of the Xamarin app 1.2.12 (real master data and
/// calculations of the owner; customers, company data and tokens replaced).
Map<String, Object?> _fixture() =>
    jsonDecode(File('test/fixtures/xamarin_backup.json').readAsStringSync()) as Map<String, Object?>;

/// The same data as the Xamarin app keeps it in `Preferences`: lists as
/// JSON strings and, as on Android, numbers as text.
Map<String, Object?> _preferences(Map<String, Object?> backup) {
  final settings = backup['AppSettings']! as Map<String, Object?>;
  String list(String key) => jsonEncode(backup[key]);
  return {
    'calculator_printers': list('Printers'),
    'calculator_materials': list('Materials'),
    'calculator_manufacturers': list('Manufacturers'),
    'calculator_machinehourrates': list('HourlyMachineRates'),
    'calculator_worksteps': list('Worksteps'),
    'calculator_customers': list('Customers'),
    'calculator_calculations': list('Calculations'),
    'localization_culture_code': settings['Localization_CultureCode'],
    'calculator_margin': '${settings['Calculator_Margin']}',
    'calculator_taxrate': '${settings['Calculator_TaxRate']}',
    'calculator_apply_taxes': '${settings['Calculator_ApplyTaxes']}',
    'calculator_export_company_name': settings['Calculator_Export_CompanyName'],
    'calculator_export_company_logo_data': jsonEncode(base64Encode([0x89, 0x50, 0x4E, 0x47])),
    'theme_darkmode': true,
  };
}

void main() {
  group('readLegacyBackup', () {
    late LegacyData data;
    setUp(() => data = readLegacyBackup(_fixture()));

    test('reads all lists', () {
      expect(data.printers, hasLength(8));
      expect(data.materials, hasLength(10));
      expect(data.worksteps, hasLength(2));
      expect(data.customers, hasLength(2));
      expect(data.calculations, hasLength(4));
      // The list plus the machine rates only embedded in printers.
      expect(data.hourlyMachineRates.length, greaterThanOrEqualTo(3));
      // The list plus the manufacturers only embedded in printers/materials.
      expect(data.manufacturers.length, greaterThanOrEqualTo(25));
      expect(data.warnings, isEmpty);
    });

    test('converts the build volume from cm to mm', () {
      Printer3d byModel(String model) => data.printers.firstWhere((p) => p.model == model);
      final mini = byModel('Mini+');
      expect([mini.width, mini.depth, mini.height], [180, 180, 180]);
      final dlp = byModel('Photon Ultra DLP');
      expect([dlp.width, dlp.depth, dlp.height], [102, 58, 165]);
      // 1 × 1 × 1 cm is the default of the old app: not set.
      final mk3s = byModel('I3 MK3S');
      expect([mk3s.width, mk3s.depth, mk3s.height], [0, 0, 0]);
    });

    test('maps enums stored as numbers', () {
      final printer = data.printers.firstWhere((p) => p.model == 'I3 MK3S');
      expect(printer.type, Printer3dType.fdm);
      expect(printer.manufacturer?.name, 'Prusa');
      expect(printer.hourlyMachineRate?.machineHours, 308);
      expect(printer.powerConsumption, 210);

      final petg = data.materials.firstWhere((m) => m.name == 'Prusament PETG 1kg');
      expect(petg.unit, Unit3d.kilogram);
      expect(petg.unitPrice, 30);
      expect(petg.manufacturer?.countryCode, 'CZ');
      expect(data.materials.map((m) => m.materialFamily), contains(Material3dFamily.resin));
      expect(data.materials.map((m) => m.unit), contains(Unit3d.milliliters));

      final cleaning = data.worksteps.firstWhere((w) => w.name == 'Cleaning');
      expect(cleaning.calculationType, CalculationType.perPiece);
      expect(cleaning.type, WorkstepType.post);
    });

    test('reads customers', () {
      final company = data.customers.first;
      expect(company.customerId, 'K-1001');
      expect(company.isCompany, isTrue);
      expect(company.addresses.single.city, 'Musterstadt');
      expect(company.emailAddresses.single.emailAddress, 'einkauf@example.com');
      expect(data.customers.last.fullName, 'Mustermann, Erika');
    });

    test('builds print infos from files, printer and material', () {
      final calc = data.calculations.first;
      expect(calc.name, startsWith('Mein Druckauftrag'));
      expect(calc.created, DateTime.parse('2022-12-11T18:21:19.014347+01:00'));
      expect(calc.customerId, '11111111-1111-4111-8111-111111111111');
      expect(calc.failRate, 5);
      expect(calc.procedure, Material3dFamily.misc);
      final info = calc.printInfos.single;
      expect(info.fileUsage?.file?.volume, 12.98);
      expect(info.fileUsage?.file?.printTime, closeTo(1.4617, 1e-4));
      expect(info.printer?.model, 'XL');
      expect(info.materials.single.material?.name, 'Prusament PETG 1kg');
      expect(info.materials.single.percentageValue, 1);
      expect(calc.rates.map((r) => (r.type, r.value)), [
        (CalculationAttributeType.tax, 19.0),
        (CalculationAttributeType.margin, 50.0),
        (CalculationAttributeType.fixCost, 0.0),
      ]);
      final nozzle = calc.procedureAttributes.firstWhere((a) => a.attribute == ProcedureAttribute.nozzleWear);
      expect(nozzle.parameters.single.type, ProcedureParameter.nozzleWearCosts);
      expect(nozzle.parameters.single.value, 0.3);
    });

    test('the recalculated totals match the totals of the Xamarin app', () {
      final backup = _fixture();
      final stored = [
        for (final c in backup['Calculations']! as List<Object?>) ((c! as Map<String, Object?>)['TotalCosts']! as num),
      ];
      for (final (i, calc) in data.calculations.indexed) {
        final total = CostCalculator.calculate(calc).totalCosts;
        expect(total, closeTo(stored[i], 0.005), reason: calc.name);
      }
    });

    test('reads the settings that still make sense', () {
      final s = data.settings;
      expect(s.cultureCode, 'en-US');
      expect(s.currencyCulture, 'ca-ES');
      expect(s.taxRate, 19);
      expect(s.applyTaxes, isTrue);
      expect(s.margin, 50);
      expect(s.energyPrice, 0.3);
      expect(s.failRate, 5);
      expect(s.projectNameFormat, '{name} {id} {timestamp}');
      expect(s.incrementalNumber, 3);
      expect(s.company.name, 'Muster 3D-Druck GmbH');
      expect(s.company.logo, isNull);
      final profile = s.profile!;
      expect(profile.id, LegacySettings.profileId);
      expect(profile.marginRate, 50);
      expect(profile.applyProcedureSpecificAdditions, isTrue);
    });

    test('importing twice gives the same ids', () {
      final again = readLegacyBackup(jsonEncode(_fixture()));
      List<String> ids(LegacyData d) => [
        ...d.manufacturers.map((e) => e.id),
        ...d.hourlyMachineRates.map((e) => e.id),
        ...d.printers.map((e) => e.id),
        ...d.materials.map((e) => e.id),
        ...d.customers.map((e) => e.id),
        ...d.calculations.map((e) => e.id),
        for (final c in d.calculations) ...c.printInfos.map((e) => e.id),
      ];
      expect(ids(again), ids(data));
      expect(ids(data).toSet(), hasLength(ids(data).length));
    });

    test('accepts bytes with byte order mark', () {
      final bytes = [0xEF, 0xBB, 0xBF, ...utf8.encode(jsonEncode(_fixture()))];
      expect(readLegacyBackup(bytes).calculations, hasLength(4));
    });

    test('rejects other JSON', () {
      expect(isLegacyBackup({'format': 'c3dbak'}), isFalse);
      expect(() => readLegacyBackup('{"a":1}'), throwsFormatException);
    });

    test('skips broken entries with a warning', () {
      final backup = _fixture();
      (backup['Printers']! as List<Object?>).add({'Id': 'x', 'Model': 'Broken', 'Manufacturer': 'not an object'});
      (backup['Customers']! as List<Object?>).add({'Id': 'y', 'Addresses': 'nope'});
      final read = readLegacyBackup(backup);
      expect(read.printers, hasLength(9));
      expect(read.printers.last.manufacturer, isNull);
      expect(read.customers, hasLength(2));
      expect(read.warnings.single, startsWith('customer 3'));
    });
  });

  group('readLegacyPreferences', () {
    test('reads lists, settings stored as text and the logo', () {
      final prefs = _preferences(_fixture());
      expect(hasLegacyPreferences(prefs), isTrue);
      final data = readLegacyPreferences(prefs);
      expect(data.printers, hasLength(8));
      expect(data.calculations, hasLength(4));
      expect(data.settings.margin, 50);
      expect(data.settings.applyTaxes, isTrue);
      expect(data.settings.useDarkTheme, isTrue);
      expect(data.settings.company.name, 'Muster 3D-Druck GmbH');
      expect(data.settings.company.logo, [0x89, 0x50, 0x4E, 0x47]);
      // The same ids as from the backup file.
      expect(data.calculations.map((c) => c.id), readLegacyBackup(_fixture()).calculations.map((c) => c.id));
    });

    test('empty preferences are no legacy data', () {
      expect(hasLegacyPreferences({'calculator_printers': '[]'}), isFalse);
      expect(readLegacyPreferences({}).isEmpty, isTrue);
    });
  });
}

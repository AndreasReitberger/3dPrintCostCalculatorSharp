// Generates test/parity/scenarios.json: hand written scenarios that cover
// every branch of the calculation, plus seeded random scenarios.
//
// Run from the package folder: dart run tool/generate_scenarios.dart
// Then regenerate the expected values with the C# tool (see README).
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:print3d_core/print3d_core.dart';

var _counter = 0;
String id() => '00000000-0000-4000-8000-${(++_counter).toString().padLeft(12, '0')}';

Map<String, Object?> manufacturer(String name) => {'id': id(), 'name': name};

Map<String, Object?> rate({
  double machineHours = 2000,
  double replacementCosts = 800,
  int usefulLifeYears = 4,
  double interestRate = 3,
  bool perYear = true,
  double maintenance = 50,
  double location = 20,
  double energy = 0,
  double additional = 10,
  double maintenanceVar = 5,
  double energyVar = 0,
  double additionalVar = 0,
  double fix = -1,
}) => {
  'id': id(),
  'name': 'Rate',
  'perYear': perYear,
  'machineHours': machineHours,
  'replacementCosts': replacementCosts,
  'usefulLifeYears': usefulLifeYears,
  'interestRate': interestRate,
  'maintenanceCosts': maintenance,
  'locationCosts': location,
  'energyCosts': energy,
  'additionalCosts': additional,
  'maintenanceCostsVariable': maintenanceVar,
  'energyCostsVariable': energyVar,
  'additionalCostsVariable': additionalVar,
  'fixMachineHourRate': fix,
};

Map<String, Object?> printer({
  String model = 'MK4',
  String? maker = 'Prusa',
  String materialType = 'filament',
  double power = 120,
  Map<String, Object?>? hourlyRate,
  bool withRate = true,
  double width = 250,
  double depth = 210,
  double height = 220,
}) => {
  'id': id(),
  'model': model,
  if (maker != null) 'manufacturer': manufacturer(maker),
  'materialType': materialType,
  'powerConsumption': power,
  'width': width,
  'depth': depth,
  'height': height,
  if (withRate) 'hourlyMachineRate': hourlyRate ?? rate(),
};

Map<String, Object?> material({
  String name = 'PLA Black',
  String unit = 'kilogram',
  double packageSize = 1,
  double density = 1.24,
  double unitPrice = 24.99,
  String family = 'filament',
  double factorLToKg = 1,
  List<Map<String, Object?>> procedureAttributes = const [],
}) => {
  'id': id(),
  'name': name,
  'unit': unit,
  'packageSize': packageSize,
  'density': density,
  'unitPrice': unitPrice,
  'materialFamily': family,
  'factorLToKg': factorLToKg,
  'procedureAttributes': procedureAttributes,
};

Map<String, Object?> file({
  String name = 'part.gcode',
  double volume = 12.5,
  double printTime = 3.25,
  Map<String, Object?>? weight,
  bool omitWeight = false,
}) => {
  'id': id(),
  'name': name,
  'fileName': name,
  'volume': volume,
  'printTime': printTime,
  if (!omitWeight) 'weight': weight ?? {'weight': -1, 'unit': 'gram'},
};

Map<String, Object?> info({
  required Map<String, Object?> file,
  Map<String, Object?>? printer,
  List<Map<String, Object?>> materials = const [],
  int quantity = 1,
  bool multiply = true,
  double factor = 1,
  List<Map<String, Object?>> items = const [],
}) => {
  'id': id(),
  'name': file['name'],
  'fileUsage': {
    'id': id(),
    'file': file,
    'quantity': quantity,
    'multiplyPrintTimeWithQuantity': multiply,
    'printTimeQuantityFactor': factor,
  },
  'printer': ?printer,
  'materials': materials,
  'items': items,
};

Map<String, Object?> usage(Map<String, Object?>? m, [double share = 1]) => {
  'id': id(),
  'material': ?m,
  'percentageValue': share,
};

Map<String, Object?> margin(double v, {bool pct = true, bool skip = false}) => {
  'attribute': 'Margin',
  'type': 'margin',
  'value': v,
  'isPercentageValue': pct,
  'skipForCalculation': skip,
};

Map<String, Object?> tax(double v, {bool pct = true, bool skip = false}) => {
  'attribute': 'Tax',
  'type': 'tax',
  'value': v,
  'isPercentageValue': pct,
  'skipForCalculation': skip,
};

Map<String, Object?> handling(double v, {bool perFile = false, bool skipForMargin = false}) => {
  'attribute': 'HandlingFee',
  'type': 'handlingFee',
  'value': v,
  'applyPerFile': perFile,
  'skipForMargin': skipForMargin,
};

Map<String, Object?> workstep(String name, double price, String calcType, [double? value]) => {
  'id': id(),
  'workstep': {'id': id(), 'name': name, 'price': price, 'calculationType': calcType, 'type': 'post'},
  if (value != null) 'usageParameter': {'parameterType': 'quantity', 'value': value},
};

Map<String, Object?> item(
  String name,
  double packagePrice,
  double packageSize,
  double quantity, {
  Map<String, Object?>? file,
  bool? linked,
}) => {
  'id': id(),
  'item': {'id': id(), 'name': name, 'packagePrice': packagePrice, 'packageSize': packageSize},
  'quantity': quantity,
  'file': ?file,
  'linkedToFile': ?linked,
};

Map<String, Object?> calc(String name, Map<String, Object?> fields) => {
  'name': name,
  'calculation': {'id': id(), 'name': name, ...fields},
};

List<Map<String, Object?>> handWritten() {
  final s = <Map<String, Object?>>[];
  final pla = material();
  final petg = material(name: 'PETG Blue', density: 1.27, unitPrice: 29.9);

  s.add(
    calc('basic_volume_margin_tax', {
      'printInfos': [
        info(file: file(), printer: printer(), materials: [usage(pla)]),
      ],
      'rates': [margin(15), tax(19)],
    }),
  );
  s.add(
    calc('weight_in_gram', {
      'printInfos': [
        info(
          file: file(volume: 0, weight: {'weight': 120, 'unit': 'gram'}),
          printer: printer(),
          materials: [usage(pla)],
        ),
      ],
    }),
  );
  s.add(
    calc('weight_in_kilogram', {
      'printInfos': [
        info(
          file: file(volume: 0, weight: {'weight': 0.35, 'unit': 'kilogram'}),
          printer: printer(),
          materials: [usage(pla)],
        ),
      ],
      'rates': [margin(20)],
    }),
  );
  s.add(
    calc('default_weight_is_minus_one_gram', {
      'printInfos': [
        info(file: file(volume: 0, omitWeight: true), printer: printer(), materials: [usage(pla)]),
      ],
    }),
  );
  s.add(
    calc('fail_rate_and_energy', {
      'failRate': 7.5,
      'applyEnergyCost': true,
      'powerLevel': 65,
      'energyCostsPerkWh': 0.32,
      'printInfos': [
        info(file: file(printTime: 11.75), printer: printer(power: 350), materials: [usage(pla)], quantity: 3),
      ],
      'rates': [margin(12.5), tax(19)],
    }),
  );
  s.add(
    calc('handling_fee_per_file', {
      'printInfos': [
        info(file: file(), printer: printer(), materials: [usage(pla)], quantity: 4),
        info(
          file: file(name: 'b.gcode', volume: 3),
          printer: printer(),
          materials: [usage(petg)],
          quantity: 2,
        ),
      ],
      'rates': [handling(2.5, perFile: true), margin(10), tax(19)],
    }),
  );
  s.add(
    calc('handling_fee_per_project_with_margin', {
      'printInfos': [
        info(file: file(), printer: printer(), materials: [usage(pla)]),
      ],
      'rates': [handling(5), margin(10), tax(7)],
    }),
  );
  s.add(
    calc('handling_fee_per_project_skip_margin', {
      'printInfos': [
        info(file: file(), printer: printer(), materials: [usage(pla)]),
      ],
      'rates': [handling(5, skipForMargin: true), margin(10), tax(7)],
    }),
  );
  s.add(
    calc('handling_fee_type_only', {
      'printInfos': [
        info(file: file(), printer: printer(), materials: [usage(pla)]),
      ],
      'rates': [
        {'attribute': 'Fee', 'type': 'handlingFee', 'value': 3.0, 'applyPerFile': true},
      ],
    }),
  );
  s.add(
    calc('multi_material_shares', {
      'failRate': 5,
      'printInfos': [
        info(file: file(volume: 40), printer: printer(), materials: [usage(pla, 0.6), usage(petg, 0.4)], quantity: 2),
      ],
      'rates': [margin(10)],
    }),
  );
  s.add(
    calc('material_without_material_object', {
      'printInfos': [
        info(file: file(), printer: printer(), materials: [usage(null, 0.5), usage(pla, 0.5)]),
      ],
    }),
  );
  final shared = file(name: 'shared.gcode', volume: 8);
  s.add(
    calc('multi_file_two_printers_and_same_file_twice', {
      'printInfos': [
        info(
          file: file(name: 'a.gcode', volume: 22, printTime: 5),
          printer: printer(model: 'X1C', maker: 'Bambu Lab'),
          materials: [usage(pla)],
          quantity: 2,
        ),
        info(
          file: shared,
          printer: printer(model: 'Voron', maker: null, power: 300),
          materials: [usage(petg)],
        ),
        info(file: shared, printer: printer(), materials: [usage(pla)], quantity: 3),
      ],
      'applyEnergyCost': true,
      'powerLevel': 80,
      'energyCostsPerkWh': 0.4,
      'rates': [margin(18), tax(19)],
    }),
  );
  s.add(
    calc('print_time_quantity_options', {
      'printInfos': [
        info(file: file(printTime: 2), printer: printer(), materials: [usage(pla)], quantity: 5, multiply: false),
        info(
          file: file(name: 'plate.gcode', printTime: 6),
          printer: printer(),
          materials: [usage(pla)],
          quantity: 4,
          factor: 0.25,
        ),
      ],
    }),
  );
  s.add(
    calc('worksteps', {
      'printInfos': [
        info(file: file(), printer: printer(), materials: [usage(pla)], quantity: 3),
        info(
          file: file(name: 'c.gcode'),
          printer: printer(),
          materials: [usage(pla)],
          quantity: 2,
        ),
      ],
      'workstepUsages': [
        workstep('Sanding', 1.5, 'perPiece', 2),
        workstep('Setup', 12, 'perJob', 1),
        workstep('Painting', 30, 'perHour', 0.75),
        workstep('No parameter', 99, 'perPiece'),
        {'id': id()},
      ],
      'rates': [margin(10), tax(19)],
    }),
  );
  final linkedFile = file(name: 'linked.gcode', volume: 5);
  s.add(
    calc('additional_items', {
      'printInfos': [
        info(
          file: linkedFile,
          printer: printer(),
          materials: [usage(pla)],
          quantity: 3,
          items: [
            item('Magnet', 9.99, 50, 4),
            {'id': id(), 'quantity': 2},
          ],
        ),
        info(
          file: file(name: 'other.gcode'),
          printer: printer(),
          materials: [usage(pla)],
        ),
      ],
      'additionalItems': [
        item('Screw M3', 6.5, 100, 8, file: linkedFile),
        item('Box', 1.2, 1, 1),
        item('Forced link', 2, 1, 1, linked: true),
        {'id': id(), 'quantity': 1},
      ],
      'rates': [margin(10), tax(19)],
    }),
  );
  s.add(
    calc('custom_additions', {
      'printInfos': [
        info(file: file(), printer: printer(), materials: [usage(pla)], quantity: 2),
        info(
          file: file(name: 'd.gcode'),
          printer: printer(),
          materials: [usage(pla)],
        ),
      ],
      'customAdditions': [
        {'id': id(), 'name': 'Risk', 'percentage': 5, 'order': 2, 'calculationType': 'beforeApplyingMargin'},
        {'id': id(), 'name': 'Packaging', 'percentage': 2.5, 'order': 0, 'calculationType': 'beforeApplyingMargin'},
        {'id': id(), 'name': 'Risk2', 'percentage': 1.5, 'order': 2, 'calculationType': 'beforeApplyingMargin'},
        {'id': id(), 'name': 'Discount', 'percentage': -3, 'order': 1, 'calculationType': 'afterApplyingMargin'},
        {'id': id(), 'name': 'Express', 'percentage': 10, 'order': 0, 'calculationType': 'afterApplyingMargin'},
      ],
      'rates': [margin(10), tax(19)],
    }),
  );
  s.add(
    calc('enhanced_margin_excludes', {
      'applyEnhancedMarginSettings': true,
      'excludePrinterCostsFromMarginCalculation': true,
      'excludeMaterialCostsFromMarginCalculation': true,
      'excludeWorkstepsFromMarginCalculation': true,
      'printInfos': [
        info(file: file(), printer: printer(), materials: [usage(pla)], quantity: 2),
      ],
      'workstepUsages': [workstep('Sanding', 1.5, 'perPiece', 2)],
      'rates': [handling(1, perFile: true), margin(25), tax(19)],
    }),
  );
  s.add(
    calc('enhanced_margin_flag_without_excludes', {
      'applyEnhancedMarginSettings': true,
      'printInfos': [
        info(file: file(), printer: printer(), materials: [usage(pla)]),
      ],
      'rates': [margin(25)],
    }),
  );
  s.add(
    calc('margin_and_tax_absolute_and_skipped', {
      'printInfos': [
        info(file: file(), printer: printer(), materials: [usage(pla)]),
      ],
      'rates': [margin(4.5, pct: false), tax(19, skip: true)],
    }),
  );
  s.add(
    calc('margin_skipped', {
      'printInfos': [
        info(file: file(), printer: printer(), materials: [usage(pla)]),
      ],
      'rates': [handling(5), margin(30, skip: true), tax(19)],
    }),
  );
  s.add(
    calc('rate_skip_for_margin_per_file', {
      'printInfos': [
        info(file: file(), printer: printer(), materials: [usage(pla)], quantity: 2),
      ],
      'rates': [handling(2, perFile: true, skipForMargin: true), margin(20), tax(19)],
    }),
  );
  s.add(
    calc('procedure_additions_filament', {
      'applyProcedureSpecificAdditions': true,
      'procedure': 'filament',
      'printInfos': [
        info(file: file(), printer: printer(), materials: [usage(pla)], quantity: 2),
      ],
      'procedureAdditions': [
        {
          'id': id(),
          'name': 'Nozzle wear',
          'targetFamily': 'filament',
          'target': 'machine',
          'parameters': [
            {'type': 'replacementCosts', 'price': 15, 'quantityInPackage': 1, 'wearFactor': 0.5},
          ],
        },
        {
          'id': id(),
          'name': 'Glue stick',
          'targetFamily': 'filament',
          'target': 'material',
          'parameters': [
            {'type': 'consumableGoods', 'price': 4, 'quantityInPackage': 20, 'amountTakenForCalculation': 1.5},
          ],
        },
        {
          'id': id(),
          'name': 'Two params, last wins',
          'targetFamily': 'filament',
          'target': 'general',
          'parameters': [
            {'type': 'consumableGoods', 'price': 10, 'quantityInPackage': 2, 'amountTakenForCalculation': 1},
            {'type': 'replacementCosts', 'price': 100, 'quantityInPackage': 4, 'wearFactor': 2},
            {'type': 'machineCosts', 'price': 1000},
          ],
        },
        {
          'id': id(),
          'name': 'Disabled',
          'enabled': false,
          'targetFamily': 'filament',
          'target': 'general',
          'parameters': [
            {'type': 'consumableGoods', 'price': 50},
          ],
        },
        {
          'id': id(),
          'name': 'Resin only',
          'targetFamily': 'resin',
          'target': 'machine',
          'parameters': [
            {'type': 'consumableGoods', 'price': 50},
          ],
        },
      ],
      'rates': [margin(10), tax(19)],
    }),
  );
  // Own id range, so the ids of the scenarios after it do not shift (#286).
  final countBefore286 = _counter;
  _counter = 286000;
  s.add(
    calc('package_size_and_quantity_zero', {
      'applyProcedureSpecificAdditions': true,
      'procedure': 'filament',
      'printInfos': [
        info(
          file: file(),
          printer: printer(),
          materials: [
            usage(material(name: 'Unknown package', packageSize: 0), 0.5),
            usage(pla, 0.5),
          ],
        ),
      ],
      'additionalItems': [item('Free sample', 3, 0, 2)],
      'procedureAdditions': [
        {
          'id': id(),
          'name': 'Package quantity not set',
          'targetFamily': 'filament',
          'target': 'general',
          'parameters': [
            {'type': 'consumableGoods', 'price': 4, 'quantityInPackage': 0, 'amountTakenForCalculation': 1},
            {'type': 'replacementCosts', 'price': 20, 'quantityInPackage': 2, 'wearFactor': 1},
          ],
        },
      ],
      'rates': [margin(10), tax(19)],
    }),
  );
  _counter = countBefore286;
  s.add(
    calc('procedure_attributes_printer_level', {
      'applyProcedureSpecificAdditions': true,
      'procedure': 'resin',
      'printInfos': [
        info(
          file: file(),
          printer: printer(materialType: 'resin', model: 'Mars'),
          materials: [
            usage(material(name: 'Resin Grey', unit: 'liters', density: 1.1, unitPrice: 39, family: 'resin')),
          ],
          quantity: 3,
        ),
        info(
          file: file(name: 'e.ctb'),
          printer: printer(materialType: 'resin', model: 'Mars 2'),
          materials: [
            usage(
              material(
                name: 'Resin Clear',
                unit: 'milliliters',
                packageSize: 500,
                density: 1.05,
                unitPrice: 22,
                family: 'resin',
              ),
            ),
          ],
        ),
      ],
      'procedureAttributes': [
        {
          'family': 'resin',
          'attribute': 'glovesCosts',
          'level': 'printer',
          'perPiece': true,
          'parameters': [
            {'type': 'gloveCosts', 'value': 0.35},
            {'type': 'washingCosts', 'value': 0.8},
          ],
        },
        {
          'family': 'resin',
          'attribute': 'resinTankWear',
          'level': 'printer',
          'perFile': true,
          'parameters': [
            {'type': 'resinTankWearCosts', 'value': 1.2},
            {'type': 'resinTankWearCosts', 'value': 0.3},
          ],
        },
        {
          'family': 'filament',
          'attribute': 'nozzleWear',
          'level': 'printer',
          'parameters': [
            {'type': 'nozzleWearCosts', 'value': 9},
          ],
        },
        {
          'family': 'resin',
          'attribute': 'multiMaterial',
          'level': 'calculation',
          'parameters': [
            {'type': 'multiMaterialCalculation', 'value': 1},
          ],
        },
      ],
      'rates': [margin(10), tax(19)],
    }),
  );
  final powder = material(
    name: 'PA12',
    unit: 'kilogram',
    density: 0.95,
    unitPrice: 80,
    family: 'powder',
    factorLToKg: 0.45,
    procedureAttributes: [
      {'family': 'powder', 'attribute': 'materialRefreshingRatio', 'value': 30},
    ],
  );
  s.add(
    calc('powder_refresh', {
      'applyProcedureSpecificAdditions': true,
      'procedure': 'powder',
      'printInfos': [
        info(
          file: file(volume: 60),
          printer: printer(materialType: 'powder', model: 'Fuse 1'),
          materials: [usage(powder)],
          quantity: 2,
        ),
        info(
          file: file(name: 'f.stl', volume: 10),
          printer: printer(materialType: 'powder', model: 'Fuse 1'),
          materials: [usage(powder)],
        ),
      ],
      'procedureAttributes': [
        {
          'family': 'powder',
          'attribute': 'materialRefreshingRatio',
          'level': 'material',
          'parameters': [
            {'type': 'minPowderNeeded', 'value': 5.5},
          ],
        },
      ],
      'rates': [margin(10), tax(19)],
    }),
  );
  s.add(
    calc('powder_without_refresh_ratio', {
      'applyProcedureSpecificAdditions': true,
      'procedure': 'powder',
      'printInfos': [
        info(
          file: file(volume: 60),
          printer: printer(materialType: 'powder'),
          materials: [usage(material(name: 'PA11', family: 'powder', unitPrice: 70))],
        ),
      ],
      'procedureAttributes': [
        {
          'family': 'powder',
          'attribute': 'materialRefreshingRatio',
          'level': 'material',
          'parameters': [
            {'type': 'minPowderNeeded', 'value': 5.5},
          ],
        },
      ],
    }),
  );
  s.add(
    calc('hourly_rates_variants', {
      'printInfos': [
        info(
          file: file(),
          printer: printer(hourlyRate: rate(perYear: false, machineHours: 160)),
          materials: [usage(pla)],
        ),
        info(
          file: file(name: 'g.gcode'),
          printer: printer(hourlyRate: rate(fix: 1.75)),
          materials: [usage(pla)],
        ),
        info(
          file: file(name: 'h.gcode'),
          printer: printer(hourlyRate: rate(machineHours: 0)),
          materials: [usage(pla)],
        ),
        info(
          file: file(name: 'i.gcode'),
          printer: printer(hourlyRate: rate(replacementCosts: 0, usefulLifeYears: 0, interestRate: 0)),
          materials: [usage(pla)],
        ),
        info(
          file: file(name: 'j.gcode'),
          printer: printer(withRate: false),
          materials: [usage(pla)],
        ),
        info(
          file: file(name: 'k.gcode'),
          materials: [usage(pla)],
        ),
      ],
      'rates': [margin(10)],
    }),
  );
  s.add(
    calc('error_share_above_one', {
      'printInfos': [
        info(file: file(), printer: printer(), materials: [usage(pla, 0.7), usage(petg, 0.5)]),
      ],
    }),
  );
  s.add(
    calc('error_share_zero', {
      'printInfos': [info(file: file(), printer: printer(), materials: [])],
    }),
  );
  // Own id range, so the ids of the scenarios after it do not shift (#283).
  final countBefore283 = _counter;
  _counter = 283000;
  s.add(
    calc('shares_with_rounding_error', {
      'printInfos': [
        info(
          file: file(volume: 30),
          printer: printer(),
          // 0.34 + 0.56 + 0.1 = 1.0000000000000002
          materials: [
            usage(pla, 0.34),
            usage(petg, 0.56),
            usage(material(name: 'ASA Grey', density: 1.07, unitPrice: 27.5), 0.1),
          ],
          quantity: 2,
        ),
      ],
      'rates': [margin(10)],
    }),
  );
  _counter = countBefore283;
  s.add(
    calc('info_without_file', {
      'printInfos': [
        {'id': id(), 'name': 'empty'},
        info(file: file(), printer: printer(), materials: [usage(pla)]),
      ],
      'rates': [tax(19)],
    }),
  );
  s.add(
    calc('empty_calculation', {
      'rates': [handling(5), margin(10), tax(19)],
      'workstepUsages': [workstep('Setup', 12, 'perJob', 1)],
    }),
  );
  // Own id range, so the ids of the other scenarios do not shift (#302).
  final countBefore302 = _counter;
  _counter = 302000;
  Map<String, Object?> projectCosts(String name, Map<String, Object?> extra) => calc(name, {
    'applyMarginToProjectCosts': true,
    'applyProcedureSpecificAdditions': true,
    'procedure': 'filament',
    'printInfos': [
      info(file: file(), printer: printer(), materials: [usage(pla)], quantity: 3),
    ],
    'workstepUsages': [workstep('Setup', 12, 'perJob', 1), workstep('Sanding', 2.5, 'perPiece', 3)],
    'additionalItems': [item('Box', 9.9, 10, 2)],
    'procedureAdditions': [
      {
        'id': id(),
        'name': 'Nozzle wear',
        'targetFamily': 'filament',
        'target': 'general',
        'parameters': [
          {'type': 'replacementCosts', 'price': 20, 'quantityInPackage': 2, 'wearFactor': 1},
        ],
      },
    ],
    ...extra,
  });
  s.add(
    projectCosts('margin_on_project_costs', {
      'rates': [margin(15), tax(19), handling(4)],
    }),
  );
  s.add(
    projectCosts('margin_on_project_costs_without_worksteps', {
      'applyEnhancedMarginSettings': true,
      'excludeWorkstepsFromMarginCalculation': true,
      'rates': [margin(15), tax(19)],
    }),
  );
  s.add(
    projectCosts('margin_on_project_costs_skipped', {
      'rates': [margin(15, skip: true), tax(19)],
    }),
  );
  _counter = countBefore302;
  // Own id range (#306): calculations with a profile applied by applyProfile.
  final countBefore306 = _counter;
  _counter = 306000;
  Map<String, Object?> withProfile(String name, Calculation3dProfile profile, Map<String, Object?> fields) {
    final base = Calculation3d.fromJson({'id': id(), 'name': name, ...fields});
    return {'name': name, 'calculation': applyProfile(base, profile).toJson()};
  }

  final fdmProfile = Calculation3dProfile(
    id: id(),
    failRate: 5,
    applyTaxRate: true,
    taxRate: 19,
    marginRate: 30,
    handlingsFee: 2.5,
    handlingFeePerFile: true,
    applyEnergyCost: true,
    powerLevel: 60,
    energyCostsPerkWh: 0.32,
    applyProcedureSpecificAdditions: true,
    applyNozzleWearCosts: true,
    nozzleReplacementCosts: 18,
    nozzleWearFactorPerPrintJob: 1.5,
    applyPrintSheetWearCosts: true,
    printSheetReplacementCosts: 45,
    printSheetWearFactorPerPrintJob: 0.4,
    applyMultiMaterialCosts: true,
    multiMaterialChangeCosts: 0.04,
    multiMaterialChangesPerPrint: 25,
    worksteps: [WorkstepUsage.fromJson(workstep('Setup', 8, 'perJob', 1))],
  );
  s.add(
    withProfile('profile_filament', fdmProfile, {
      'printInfos': [
        info(file: file(), printer: printer(), materials: [usage(pla)], quantity: 3),
        info(
          file: file(name: 'b.gcode', printTime: 1.5),
          printer: printer(),
          materials: [usage(petg)],
        ),
      ],
    }),
  );
  s.add(
    withProfile('profile_filament_without_tax', fdmProfile.copyWith(applyTaxRate: false, handlingFeePerFile: false), {
      'printInfos': [
        info(file: file(), printer: printer(), materials: [usage(pla)], quantity: 2),
      ],
    }),
  );
  final resinProfile = Calculation3dProfile(
    id: id(),
    taxRate: 19,
    applyTaxRate: true,
    marginRate: 20,
    applyProcedureSpecificAdditions: true,
    applyResinGlovesCosts: true,
    glovesPerPrintJob: 2,
    glovesInPackage: 100,
    glovesPackagePrice: 12.99,
    applyResinFilterCosts: true,
    filtersPerPrintJob: 1,
    filtersInPackage: 10,
    filtersPackagePrice: 7.5,
    applyResinWashingCosts: true,
    isopropanolContainerContent: 5,
    isopropanolContainerPrice: 24.9,
    isopropanolPerPrintJob: 0.15,
    applyResinCuringCosts: true,
    curingCostsPerHour: 0.45,
    curingDurationInMintues: 12,
    applyResinTankWearCosts: true,
    resinTankReplacementCosts: 32,
    resinTankWearFactorPerPrintJob: 2,
  );
  final resin = material(name: 'Standard Grey', unit: 'liters', density: 1.1, unitPrice: 39.9, family: 'resin');
  s.add(
    withProfile('profile_resin', resinProfile, {
      'printInfos': [
        info(
          file: file(name: 'mini.ctb', volume: 30),
          printer: printer(materialType: 'resin', model: 'Mars'),
          materials: [usage(resin)],
          quantity: 4,
        ),
      ],
    }),
  );
  final pa12 = material(
    name: 'PA12 Profile',
    density: 0.95,
    unitPrice: 80,
    family: 'powder',
    factorLToKg: 0.45,
    procedureAttributes: [
      {'id': id(), 'family': 'powder', 'attribute': 'materialRefreshingRatio', 'value': 30},
    ],
  );
  s.add(
    withProfile(
      'profile_powder',
      Calculation3dProfile(
        id: id(),
        marginRate: 25,
        applyProcedureSpecificAdditions: true,
        applySLSRefreshing: true,
        powderInBuildArea: 4.5,
      ),
      {
        'procedure': 'powder',
        'printInfos': [
          info(
            file: file(volume: 40),
            printer: printer(materialType: 'powder', model: 'Fuse 1'),
            materials: [usage(pa12)],
            quantity: 2,
          ),
        ],
      },
    ),
  );
  _counter = countBefore306;
  return s;
}

List<Map<String, Object?>> randomScenarios(int count, int seed) {
  final r = Random(seed);
  double v(double max, [int digits = 2]) {
    final f = pow(10, digits);
    return (r.nextDouble() * max * f).round() / f;
  }

  final families = ['filament', 'resin', 'powder', 'misc'];
  final units = ['gram', 'kilogram', 'milliliters', 'liters'];
  final calcTypes = ['perHour', 'perJob', 'perPiece'];
  final out = <Map<String, Object?>>[];
  for (var n = 0; n < count; n++) {
    final family = families[r.nextInt(families.length)];
    final materials = List.generate(
      3,
      (i) => material(
        name: 'Mat $n-$i',
        unit: units[r.nextInt(units.length)],
        packageSize: 0.5 + v(4),
        density: 0.8 + v(1.5),
        unitPrice: 5 + v(120),
        family: family,
        factorLToKg: 0.3 + v(1),
        procedureAttributes: [
          if (r.nextBool()) {'family': family, 'attribute': 'materialRefreshingRatio', 'value': v(60)},
        ],
      ),
    );
    final infos = <Map<String, Object?>>[];
    final files = <Map<String, Object?>>[];
    for (var i = 0; i < 1 + r.nextInt(3); i++) {
      final f = file(
        name: 'r$n-$i.gcode',
        volume: r.nextInt(4) == 0 ? 0 : v(150),
        printTime: v(30),
        weight: {'weight': v(500), 'unit': r.nextBool() ? 'gram' : 'kilogram'},
      );
      files.add(f);
      final split = r.nextBool();
      final share = split ? 0.25 + v(0.5) : 1.0;
      infos.add(
        info(
          file: f,
          printer: printer(
            model: 'P$n-$i',
            maker: r.nextBool() ? 'Maker' : null,
            materialType: family,
            power: v(600),
            hourlyRate: rate(
              perYear: r.nextBool(),
              machineHours: r.nextInt(5) == 0 ? 0 : 50 + v(3000),
              replacementCosts: v(5000),
              usefulLifeYears: r.nextInt(8),
              interestRate: v(8),
              maintenance: v(300),
              location: v(100),
              energy: v(200),
              additional: v(50),
              maintenanceVar: v(40),
              energyVar: v(40),
              additionalVar: v(40),
              fix: r.nextInt(5) == 0 ? v(5) : -1,
            ),
          ),
          materials: [
            usage(materials[r.nextInt(3)], share),
            if (split) usage(materials[r.nextInt(3)], v(1 - share, 3)),
          ],
          quantity: 1 + r.nextInt(10),
          multiply: r.nextInt(4) != 0,
          factor: r.nextBool() ? 1 : v(2),
          items: [if (r.nextBool()) item('It $n', v(20), 1 + v(50), 1 + v(5))],
        ),
      );
    }
    out.add(
      calc('random_$n', {
        'failRate': r.nextBool() ? v(15) : 0,
        'applyEnergyCost': r.nextBool(),
        'powerLevel': v(100),
        'energyCostsPerkWh': v(0.6, 3),
        'applyEnhancedMarginSettings': r.nextBool(),
        'excludePrinterCostsFromMarginCalculation': r.nextBool(),
        'excludeMaterialCostsFromMarginCalculation': r.nextBool(),
        'excludeWorkstepsFromMarginCalculation': r.nextBool(),
        'applyProcedureSpecificAdditions': r.nextBool(),
        'procedure': family,
        'printInfos': infos,
        'rates': [
          if (r.nextBool()) handling(v(10), perFile: r.nextBool(), skipForMargin: r.nextBool()),
          if (r.nextInt(5) != 0) margin(v(40), pct: r.nextInt(6) != 0, skip: r.nextInt(8) == 0),
          if (r.nextInt(5) != 0) tax(r.nextBool() ? 19 : 7, skip: r.nextInt(8) == 0),
        ],
        'workstepUsages': [
          for (var i = 0; i < r.nextInt(4); i++) workstep('WS $n-$i', v(40), calcTypes[r.nextInt(3)], v(5)),
        ],
        'additionalItems': [
          for (var i = 0; i < r.nextInt(3); i++)
            item('Add $n-$i', v(30), 1 + v(100), 1 + v(10), file: r.nextBool() ? files[r.nextInt(files.length)] : null),
        ],
        'customAdditions': [
          for (var i = 0; i < r.nextInt(4); i++)
            {
              'id': id(),
              'name': 'CA $n-$i',
              'percentage': v(20) - 5,
              'order': r.nextInt(3),
              'calculationType': r.nextBool() ? 'beforeApplyingMargin' : 'afterApplyingMargin',
            },
        ],
        'procedureAttributes': [
          {
            'family': family,
            'attribute': 'materialRefreshingRatio',
            'level': 'material',
            'parameters': [
              {'type': 'minPowderNeeded', 'value': v(20)},
            ],
          },
          {
            'family': family,
            'attribute': 'custom',
            'level': 'printer',
            'perPiece': r.nextBool(),
            'perFile': r.nextBool(),
            'parameters': [
              {'type': 'plainCosts', 'value': v(5)},
              {'type': 'filterCosts', 'value': v(5)},
            ],
          },
        ],
        'procedureAdditions': [
          for (final target in ['general', 'machine', 'material'])
            {
              'id': id(),
              'name': 'PA $n $target',
              'targetFamily': family,
              'target': target,
              'enabled': r.nextInt(4) != 0,
              'parameters': [
                {
                  'type': r.nextBool() ? 'replacementCosts' : 'consumableGoods',
                  'price': v(100),
                  'quantityInPackage': 1 + v(20),
                  'amountTakenForCalculation': v(3),
                  'wearFactor': v(5),
                },
              ],
            },
        ],
      }),
    );
  }
  return out;
}

void main() {
  final scenarios = [...handWritten(), ...randomScenarios(60, 266)];
  final json = const JsonEncoder.withIndent('  ').convert({
    'description':
        'Parity scenarios for print3d_core. Generated by tool/generate_scenarios.dart; '
        'expected values come from tools/ParityVectors (C#).',
    'scenarios': scenarios,
  });
  File('test/parity/scenarios.json').writeAsStringSync('$json\n');
  stdout.writeln('Wrote ${scenarios.length} scenarios');
}

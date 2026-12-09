import 'dart:convert';

import 'package:print3d_core/print3d_core.dart';
import 'package:test/test.dart';

Map<String, Object?> roundTrip(Map<String, Object?> json) => jsonDecode(jsonEncode(json)) as Map<String, Object?>;

void main() {
  final may = DateTime.utc(2026, 5, 10, 8);

  group('stock', () {
    test('converts between units of the same kind', () {
      expect(convertAmount(500, Unit3d.gram, Unit3d.kilogram), 0.5);
      expect(convertAmount(1.5, Unit3d.kilogram, Unit3d.gram), 1500);
      expect(convertAmount(2, Unit3d.metricTons, Unit3d.kilogram), 2000);
      expect(convertAmount(250, Unit3d.milliliters, Unit3d.liters), 0.25);
      expect(convertAmount(3, Unit3d.gram, Unit3d.gram), 3);
    });

    test('books into the unit of the item and sums the stock', () {
      final add = stockTransaction(itemId: 'i', amount: 1, unit: Unit3d.kilogram, itemUnit: Unit3d.gram, dateTime: may);
      final use = stockTransaction(itemId: 'i', amount: -230, unit: Unit3d.gram, itemUnit: Unit3d.gram, dateTime: may);
      expect(add.amount, 1000);
      expect(add.unit, Unit3d.kilogram);
      expect(add.isAddition, isTrue);
      expect(use.isAddition, isFalse);
      expect(stockAmount([add, use]), 770);
      final item = Storage3dItem(id: 'i', transactions: [add, use]);
      expect(item.amount, 770);
    });

    test('is empty without transactions', () {
      expect(stockAmount(const []), 0);
      expect(const Storage3dItem(id: 'i').amount, 0);
    });
  });

  group('JSON', () {
    test('items round trip with transactions', () {
      final item = Storage3dItem(
        id: 'i1',
        name: 'PLA Black #1',
        materialId: 'm1',
        locationId: 'l1',
        lot: 'L-2026-05',
        color: '#000000',
        openedAt: may,
        transactions: [
          Storage3dTransaction(
            id: 't1',
            itemId: 'i1',
            dateTime: may,
            amount: 1000,
            calculationId: 'c1',
            note: 'New spool',
          ),
        ],
      );
      final back = Storage3dItem.fromJson(roundTrip(item.toJson()));
      expect(back, item);
      expect(back.amount, 1000);
      expect(back.transactions.single.calculationId, 'c1');
    });

    test('locations and stores round trip', () {
      const store = Storage3d(
        id: 's1',
        name: 'Workshop',
        capacity: 4,
        locations: [Storage3dLocation(id: 'l1', location: 'Shelf A', capacity: 12)],
      );
      expect(Storage3d.fromJson(roundTrip(store.toJson())), store);
      expect(const Storage3dLocation(id: 'l').capacity, 32);
    });

    test('reads the PascalCase JSON of the C# library', () {
      final item = Storage3dItem.fromJson({
        'Id': 'i1',
        'Name': 'Spool',
        'Material': {'Id': 'm1', 'Name': 'PLA'},
        'Transactions': [
          {'Id': 't1', 'DateTime': '2026-05-10T10:00:00+02:00', 'Amount': -0.25, 'Unit': 0, 'IsAddition': false},
        ],
        'Amount': -0.25,
      });
      expect(item.materialId, 'm1');
      final t = item.transactions.single;
      expect(t.unit, Unit3d.gram);
      expect(t.amount, -0.25);
      expect(t.dateTime, may);
      final transaction = Storage3dTransaction.fromJson({
        'Id': 't2',
        'Item': {'Id': 'i1'},
        'Amount': 1,
        'Unit': 4,
      });
      expect(transaction.itemId, 'i1');
      expect(transaction.unit, Unit3d.liters);
      final location = Storage3dLocation.fromJson({
        'Id': 'l1',
        'Location': 'Box 1',
        'Capacity': 8,
        'Items': <Object>[],
      });
      expect(location.location, 'Box 1');
      expect(location.capacity, 8);
    });
  });

  group('materialUsage', () {
    const pla = Material3d(id: 'pla', name: 'PLA', unitPrice: 20, density: 1.24);
    const petg = Material3d(id: 'petg', name: 'PETG', unitPrice: 25);
    Calculation3d calculation({double failRate = 0}) => Calculation3d(
      id: 'c',
      failRate: failRate,
      printInfos: const [
        Print3dInfo(
          id: 'a',
          fileUsage: File3dUsage(
            id: 'ua',
            quantity: 2,
            file: File3d(id: 'fa', fileName: 'a', printTime: 1, weight: File3dWeight(weight: 50)),
          ),
          materials: [
            Material3dUsage(id: 'm1', material: pla, percentageValue: 0.6),
            Material3dUsage(id: 'm2', material: petg, percentageValue: 0.4),
          ],
        ),
        Print3dInfo(
          id: 'b',
          fileUsage: File3dUsage(
            id: 'ub',
            file: File3d(id: 'fb', fileName: 'b', printTime: 1, volume: 10),
          ),
          materials: [Material3dUsage(id: 'm3', material: pla)],
        ),
      ],
    );

    test('sums the grams per material', () {
      final usage = materialUsage(calculation());
      expect(usage['pla'], closeTo(2 * 50 * 0.6 + 10 * 1.24, 1e-9));
      expect(usage['petg'], closeTo(2 * 50 * 0.4, 1e-9));
    });

    test('equals the usage lines of the cost calculator without fail rate', () {
      final c = calculation(failRate: 10);
      final result = CostCalculator.calculate(c);
      final plain = result.materialUsages
          .where((a) => a.item == CalculationAttributeItem.defaultItem)
          .fold<double>(0, (sum, a) => sum + a.value);
      final usage = materialUsage(c).values.fold<double>(0, (sum, v) => sum + v);
      expect(usage, closeTo(plain, 1e-9));
      expect(result.totalMaterialUsed, greaterThan(usage));
    });
  });
}

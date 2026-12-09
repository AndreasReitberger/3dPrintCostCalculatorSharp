import 'dart:convert';

import 'package:print3d_core/print3d_core.dart';
import 'package:test/test.dart';

void main() {
  final may = DateTime.utc(2026, 5, 10);
  Maintenance3d maintenance(
    String id, {
    String printerId = 'p1',
    DateTime? date,
    String category = 'nozzle',
    double extra = 0,
  }) => Maintenance3d(id: id, printerId: printerId, date: date ?? may, category: category, additionalCosts: extra);

  group('Maintenance3d', () {
    test('round trips through JSON', () {
      final m = Maintenance3d(
        id: 'm1',
        printerId: 'p1',
        description: 'Nozzle replaced',
        category: 'nozzle',
        date: may,
        duration: 0.5,
        additionalCosts: 4,
        spareparts: const [Sparepart(id: 's1', name: 'Nozzle 0.4', partnumber: 'N-04', costs: 12.5)],
      );
      final back = Maintenance3d.fromJson(jsonDecode(jsonEncode(m.toJson())) as Map<String, Object?>);
      expect(back, m);
      expect(back.spareparts.single.partnumber, 'N-04');
    });

    test('reads the PascalCase JSON of the C# library', () {
      final m = Maintenance3d.fromJson({
        'Id': 'm1',
        'Printer': {'Id': 'p9', 'Model': 'MK4'},
        'Description': 'Belt',
        'Category': 'belt',
        'Date': '2026-05-10T08:00:00+02:00',
        'Duration': 1.0,
        'AdditionalCosts': 3.0,
        'Spareparts': [
          {'Id': 's1', 'MaintenanceId': 'm1', 'Name': 'GT2 belt', 'Partnumber': 'B-2', 'Costs': 9.0},
        ],
        'Costs': 9.0,
      });
      expect(m.printerId, 'p9');
      expect(m.date, DateTime.utc(2026, 5, 10, 6));
      expect(m.spareparts.single.name, 'GT2 belt');
      expect(m.costs, 12, reason: 'spare parts plus additional costs');
    });

    test('costs are the spare parts plus the additional costs', () {
      expect(maintenance('a', extra: 5).costs, 5);
      expect(
        maintenance('a', extra: 5)
            .copyWith(
              spareparts: const [
                Sparepart(id: 's', costs: 2),
                Sparepart(id: 't', costs: 3),
              ],
            )
            .costs,
        10,
      );
    });
  });

  test('sums maintenance costs per printer and period', () {
    final all = [
      maintenance('a', extra: 10, date: DateTime.utc(2026)),
      maintenance('b', extra: 20, date: DateTime.utc(2026, 6)),
      maintenance('c', extra: 40, date: DateTime.utc(2027)),
      maintenance('d', extra: 80, printerId: 'p2', date: DateTime.utc(2026, 6)),
    ];
    expect(maintenanceCosts(all), 150);
    expect(maintenanceCosts(all, printerId: 'p1'), 70);
    expect(maintenanceCosts(all, printerId: 'p1', from: DateTime.utc(2026), to: DateTime.utc(2027)), 30);
  });

  test('finds the last maintenance of a category', () {
    final all = [
      maintenance('old', date: DateTime.utc(2026)),
      maintenance('new', date: DateTime.utc(2026, 3)),
      maintenance('belt', date: DateTime.utc(2026, 4), category: 'belt'),
      maintenance('other', date: DateTime.utc(2026, 4), printerId: 'p2'),
    ];
    expect(lastMaintenance(all, printerId: 'p1', category: 'nozzle')!.id, 'new');
    expect(lastMaintenance(all, printerId: 'p1', category: 'lube'), isNull);
  });

  group('maintenanceDue', () {
    const both = MaintenanceInterval(id: 'i', category: 'nozzle', everyPrintHours: 500, everyDays: 90);

    test('uses whichever limit is closer', () {
      final due = maintenanceDue(both, lastDone: may, printHoursSince: 100, now: may.add(const Duration(days: 45)))!;
      expect(due.hoursLeft, 400);
      expect(due.daysLeft, 45);
      expect(due.share, 0.5);
      expect(due.isDue, isFalse);
    });

    test('is due after the print hours or the days', () {
      expect(maintenanceDue(both, lastDone: may, printHoursSince: 520, now: may)!.isDue, isTrue);
      final late = maintenanceDue(both, lastDone: may, printHoursSince: 0, now: may.add(const Duration(days: 100)))!;
      expect(late.isDue, isTrue);
      expect(late.daysLeft, -10);
    });

    test('ignores switched off limits', () {
      const hours = MaintenanceInterval(id: 'h', everyPrintHours: 200);
      final due = maintenanceDue(hours, lastDone: may, printHoursSince: 50, now: may.add(const Duration(days: 900)))!;
      expect(due.daysLeft, isNull);
      expect(due.share, 0.25);
      expect(
        maintenanceDue(
          const MaintenanceInterval(id: 'none'),
          lastDone: may,
          printHoursSince: 9,
          now: may,
        ),
        isNull,
      );
    });

    test('round trips intervals through JSON', () {
      expect(MaintenanceInterval.fromJson(both.toJson()), both);
      expect(MaintenanceInterval.fromJson({'Id': 'x', 'EveryDays': 30}).everyDays, 30);
    });
  });
}

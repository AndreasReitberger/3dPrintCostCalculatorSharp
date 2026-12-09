import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

import '../json.dart';

/// A spare part used in a [Maintenance3d]. Mirrors `Sparepart`.
@immutable
class Sparepart {
  const Sparepart({required this.id, this.name = '', this.partnumber = '', this.costs = 0});

  factory Sparepart.fromJson(Json json) {
    final j = camelCaseKeys(json);
    return Sparepart(
      id: readId(j, 'id'),
      name: readString(j, 'name'),
      partnumber: readString(j, 'partnumber'),
      costs: readDouble(j, 'costs'),
    );
  }

  final String id;
  final String name;
  final String partnumber;
  final double costs;

  Sparepart copyWith({String? name, String? partnumber, double? costs}) =>
      Sparepart(id: id, name: name ?? this.name, partnumber: partnumber ?? this.partnumber, costs: costs ?? this.costs);

  Json toJson() => {'id': id, 'name': name, 'partnumber': partnumber, 'costs': costs};

  @override
  bool operator ==(Object other) => other is Sparepart && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// A maintenance or repair of a printer. Mirrors `Maintenance3d`; the
/// printer is referenced by [printerId] instead of embedded.
@immutable
class Maintenance3d {
  const Maintenance3d({
    required this.id,
    required this.date,
    this.printerId = '',
    this.description = '',
    this.category = '',
    this.duration = 0,
    this.additionalCosts = 0,
    this.spareparts = const [],
  });

  /// Reads camelCase JSON and the PascalCase JSON of the C# library, where
  /// the printer is a nested `Printer` object.
  factory Maintenance3d.fromJson(Json json) {
    final j = camelCaseKeys(json);
    final printer = readObject(j, 'printer');
    final date = j['date'];
    return Maintenance3d(
      id: readId(j, 'id'),
      printerId: j['printerId'] is String
          ? j['printerId']! as String
          : printer == null
          ? ''
          : readId(camelCaseKeys(printer), 'id'),
      description: readString(j, 'description'),
      category: readString(j, 'category'),
      date: date is String ? DateTime.parse(date) : DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      duration: readDouble(j, 'duration'),
      additionalCosts: readDouble(j, 'additionalCosts'),
      spareparts: readList(j, 'spareparts', Sparepart.fromJson),
    );
  }

  final String id;

  /// Id of the maintained printer, empty if unknown.
  final String printerId;
  final String description;

  /// Free text such as "nozzle" or "belt"; matches [MaintenanceInterval.category].
  final String category;
  final DateTime date;

  /// Working time in hours.
  final double duration;
  final double additionalCosts;
  final List<Sparepart> spareparts;

  /// Spare parts plus [additionalCosts]. Unlike the C# library before
  /// issue #308, the additional costs always count.
  double get costs => spareparts.fold(additionalCosts, (sum, p) => sum + p.costs);

  Maintenance3d copyWith({
    String? printerId,
    String? description,
    String? category,
    DateTime? date,
    double? duration,
    double? additionalCosts,
    List<Sparepart>? spareparts,
  }) => Maintenance3d(
    id: id,
    printerId: printerId ?? this.printerId,
    description: description ?? this.description,
    category: category ?? this.category,
    date: date ?? this.date,
    duration: duration ?? this.duration,
    additionalCosts: additionalCosts ?? this.additionalCosts,
    spareparts: spareparts ?? this.spareparts,
  );

  Json toJson() => {
    'id': id,
    'printerId': printerId,
    'description': description,
    'category': category,
    'date': date.toUtc().toIso8601String(),
    'duration': duration,
    'additionalCosts': additionalCosts,
    'spareparts': [for (final p in spareparts) p.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      other is Maintenance3d &&
      other.id == id &&
      other.printerId == printerId &&
      other.description == description &&
      other.category == category &&
      other.date == date &&
      other.duration == duration &&
      other.additionalCosts == additionalCosts &&
      const ListEquality<Sparepart>().equals(other.spareparts, spareparts);

  @override
  int get hashCode => id.hashCode;
}

/// How often a printer needs a maintenance of a [category]: every
/// [everyPrintHours] print hours and/or every [everyDays] days, whichever
/// comes first. A value of 0 switches that limit off. Not in the C# library.
@immutable
class MaintenanceInterval {
  const MaintenanceInterval({required this.id, this.category = '', this.everyPrintHours = 0, this.everyDays = 0});

  factory MaintenanceInterval.fromJson(Json json) {
    final j = camelCaseKeys(json);
    return MaintenanceInterval(
      id: readId(j, 'id'),
      category: readString(j, 'category'),
      everyPrintHours: readDouble(j, 'everyPrintHours'),
      everyDays: readInt(j, 'everyDays'),
    );
  }

  final String id;
  final String category;
  final double everyPrintHours;
  final int everyDays;

  MaintenanceInterval copyWith({String? category, double? everyPrintHours, int? everyDays}) => MaintenanceInterval(
    id: id,
    category: category ?? this.category,
    everyPrintHours: everyPrintHours ?? this.everyPrintHours,
    everyDays: everyDays ?? this.everyDays,
  );

  Json toJson() => {'id': id, 'category': category, 'everyPrintHours': everyPrintHours, 'everyDays': everyDays};

  @override
  bool operator ==(Object other) =>
      other is MaintenanceInterval &&
      other.id == id &&
      other.category == category &&
      other.everyPrintHours == everyPrintHours &&
      other.everyDays == everyDays;

  @override
  int get hashCode => id.hashCode;
}

/// How far a [MaintenanceInterval] has run.
@immutable
class MaintenanceDue {
  const MaintenanceDue({required this.share, this.hoursLeft, this.daysLeft});

  /// Used share of the interval, the larger one of hours and days: 0 right
  /// after a maintenance, 1 or more when due.
  final double share;

  /// Print hours until due (negative when overdue), `null` without an hour limit.
  final double? hoursLeft;

  /// Days until due (negative when overdue), `null` without a day limit.
  final int? daysLeft;

  bool get isDue => share >= 1;
}

/// The due state of [interval]. [lastDone] is the date of the last
/// maintenance of its category (or when the printer was put into service),
/// [printHoursSince] the print hours since then. `null` if the interval has
/// no limit.
MaintenanceDue? maintenanceDue(
  MaintenanceInterval interval, {
  required DateTime lastDone,
  required double printHoursSince,
  required DateTime now,
}) {
  double? hoursLeft;
  int? daysLeft;
  var share = 0.0;
  if (interval.everyPrintHours > 0) {
    hoursLeft = interval.everyPrintHours - printHoursSince;
    share = printHoursSince / interval.everyPrintHours;
  }
  if (interval.everyDays > 0) {
    final days = _days(lastDone, now);
    daysLeft = interval.everyDays - days;
    final dayShare = days / interval.everyDays;
    if (dayShare > share) share = dayShare;
  }
  if (hoursLeft == null && daysLeft == null) return null;
  return MaintenanceDue(share: share < 0 ? 0 : share, hoursLeft: hoursLeft, daysLeft: daysLeft);
}

/// Whole calendar days from [from] to [to], ignoring the time of day and
/// daylight saving changes.
int _days(DateTime from, DateTime to) {
  DateTime day(DateTime d) => DateTime.utc(d.year, d.month, d.day);
  return day(to.toLocal()).difference(day(from.toLocal())).inDays;
}

/// The last maintenance of [category] for [printerId], or `null`.
Maintenance3d? lastMaintenance(
  Iterable<Maintenance3d> maintenances, {
  required String printerId,
  required String category,
}) => maintenances.where((m) => m.printerId == printerId && m.category == category).sortedBy((m) => m.date).lastOrNull;

/// Sum of [Maintenance3d.costs] of the [maintenances] of [printerId] (all
/// printers if `null`) dated from [from] (inclusive) to [to] (exclusive).
double maintenanceCosts(Iterable<Maintenance3d> maintenances, {String? printerId, DateTime? from, DateTime? to}) =>
    maintenances
        .where(
          (m) =>
              (printerId == null || m.printerId == printerId) &&
              (from == null || !m.date.isBefore(from)) &&
              (to == null || m.date.isBefore(to)),
        )
        .fold(0, (sum, m) => sum + m.costs);

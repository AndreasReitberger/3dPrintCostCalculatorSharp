import 'package:meta/meta.dart';

import '../enums.dart';
import '../json.dart';

/// A work step (pre/post processing). Mirrors `Workstep`.
@immutable
class Workstep {
  const Workstep({
    required this.id,
    this.name = '',
    this.price = 0,
    this.calculationType = CalculationType.perHour,
    this.type = WorkstepType.pre,
    this.note = '',
  });

  factory Workstep.fromJson(Json json) => Workstep(
    id: readId(json, 'id'),
    name: readString(json, 'name'),
    price: readDouble(json, 'price'),
    calculationType: readEnum(json, 'calculationType', CalculationType.values, CalculationType.perHour),
    type: readEnum(json, 'type', WorkstepType.values, WorkstepType.pre),
    note: readString(json, 'note'),
  );

  final String id;
  final String name;
  final double price;
  final CalculationType calculationType;
  final WorkstepType type;
  final String note;

  Workstep copyWith({
    String? name,
    double? price,
    CalculationType? calculationType,
    WorkstepType? type,
    String? note,
  }) => Workstep(
    id: id,
    name: name ?? this.name,
    price: price ?? this.price,
    calculationType: calculationType ?? this.calculationType,
    type: type ?? this.type,
    note: note ?? this.note,
  );

  Json toJson() => {
    'id': id,
    'name': name,
    'price': price,
    'calculationType': calculationType.name,
    'type': type.name,
    'note': note,
  };

  @override
  bool operator ==(Object other) => other is Workstep && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Mirrors `WorkstepUsageParameter`.
@immutable
class WorkstepUsageParameter {
  const WorkstepUsageParameter({this.parameterType = WorkstepUsageParameterType.quantity, this.value = 0});

  factory WorkstepUsageParameter.fromJson(Json json) => WorkstepUsageParameter(
    parameterType: readEnum(
      json,
      'parameterType',
      WorkstepUsageParameterType.values,
      WorkstepUsageParameterType.quantity,
    ),
    value: readDouble(json, 'value'),
  );

  final WorkstepUsageParameterType parameterType;
  final double value;

  Json toJson() => {'parameterType': parameterType.name, 'value': value};
}

/// A work step used in a calculation. Mirrors `WorkstepUsage`.
@immutable
class WorkstepUsage {
  const WorkstepUsage({required this.id, this.workstep, this.usageParameter});

  factory WorkstepUsage.fromJson(Json json) {
    final ws = readObject(json, 'workstep');
    final p = readObject(json, 'usageParameter');
    return WorkstepUsage(
      id: readId(json, 'id'),
      workstep: ws == null ? null : Workstep.fromJson(ws),
      usageParameter: p == null ? null : WorkstepUsageParameter.fromJson(p),
    );
  }

  final String id;
  final Workstep? workstep;
  final WorkstepUsageParameter? usageParameter;

  /// Price × parameter value (duration or quantity), 0 if either is missing.
  double get totalCosts {
    final ws = workstep;
    final p = usageParameter;
    if (ws == null || p == null) return 0;
    return ws.price * p.value;
  }

  WorkstepUsage copyWith({Workstep? Function()? workstep, WorkstepUsageParameter? Function()? usageParameter}) =>
      WorkstepUsage(
        id: id,
        workstep: workstep != null ? workstep() : this.workstep,
        usageParameter: usageParameter != null ? usageParameter() : this.usageParameter,
      );

  Json toJson() => {
    'id': id,
    if (workstep != null) 'workstep': workstep!.toJson(),
    if (usageParameter != null) 'usageParameter': usageParameter!.toJson(),
  };
}

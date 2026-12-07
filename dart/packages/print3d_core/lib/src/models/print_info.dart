import 'package:meta/meta.dart';

import '../json.dart';
import 'file.dart';
import 'item.dart';
import 'material.dart';
import 'printer.dart';

/// One print job of a calculation: a file, the printer and the materials
/// used. Mirrors `Print3dInfo`.
@immutable
class Print3dInfo {
  const Print3dInfo({
    required this.id,
    this.name = '',
    this.fileUsage,
    this.printer,
    this.items = const [],
    this.materials = const [],
  });

  factory Print3dInfo.fromJson(Json json) {
    final fu = readObject(json, 'fileUsage');
    final printer = readObject(json, 'printer');
    return Print3dInfo(
      id: readId(json, 'id'),
      name: readString(json, 'name'),
      fileUsage: fu == null ? null : File3dUsage.fromJson(fu),
      printer: printer == null ? null : Printer3d.fromJson(printer),
      items: readList(json, 'items', Item3dUsage.fromJson),
      materials: readList(json, 'materials', Material3dUsage.fromJson),
    );
  }

  final String id;
  final String name;
  final File3dUsage? fileUsage;
  final Printer3d? printer;
  final List<Item3dUsage> items;
  final List<Material3dUsage> materials;

  Print3dInfo copyWith({
    String? name,
    File3dUsage? Function()? fileUsage,
    Printer3d? Function()? printer,
    List<Item3dUsage>? items,
    List<Material3dUsage>? materials,
  }) => Print3dInfo(
    id: id,
    name: name ?? this.name,
    fileUsage: fileUsage != null ? fileUsage() : this.fileUsage,
    printer: printer != null ? printer() : this.printer,
    items: items ?? this.items,
    materials: materials ?? this.materials,
  );

  Json toJson() => {
    'id': id,
    'name': name,
    if (fileUsage != null) 'fileUsage': fileUsage!.toJson(),
    if (printer != null) 'printer': printer!.toJson(),
    'items': [for (final i in items) i.toJson()],
    'materials': [for (final m in materials) m.toJson()],
  };
}

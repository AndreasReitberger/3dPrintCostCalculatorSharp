import 'package:meta/meta.dart';

import '../json.dart';
import 'file.dart';
import 'manufacturer.dart';

/// An additional item (screws, magnets, packaging, ...). Mirrors `Item3d`.
@immutable
class Item3d {
  const Item3d({
    required this.id,
    this.name = '',
    this.sku = '',
    this.manufacturer,
    this.packageSize = 1,
    this.packagePrice = 0,
    this.tax = 0,
    this.priceIncludesTax = true,
    this.uri = '',
    this.note = '',
    this.safetyDatasheet = '',
    this.technicalDatasheet = '',
  });

  factory Item3d.fromJson(Json json) {
    final manufacturer = readObject(json, 'manufacturer');
    return Item3d(
      id: readId(json, 'id'),
      name: readString(json, 'name'),
      sku: readString(json, 'sku'),
      manufacturer: manufacturer == null ? null : Manufacturer.fromJson(manufacturer),
      packageSize: readDouble(json, 'packageSize', 1),
      packagePrice: readDouble(json, 'packagePrice'),
      tax: readDouble(json, 'tax'),
      priceIncludesTax: readBool(json, 'priceIncludesTax', true),
      uri: readString(json, 'uri'),
      note: readString(json, 'note'),
      safetyDatasheet: readString(json, 'safetyDatasheet'),
      technicalDatasheet: readString(json, 'technicalDatasheet'),
    );
  }

  final String id;
  final String name;
  final String sku;
  final Manufacturer? manufacturer;
  final double packageSize;
  final double packagePrice;
  final double tax;
  final bool priceIncludesTax;
  final String uri;
  final String note;
  final String safetyDatasheet;
  final String technicalDatasheet;

  /// FIX(#286): a package size of 0 gives no price instead of a division by zero.
  double get pricePerPiece => packageSize > 0 ? packagePrice / packageSize : 0;

  Item3d copyWith({
    String? name,
    String? sku,
    Manufacturer? Function()? manufacturer,
    double? packageSize,
    double? packagePrice,
    double? tax,
    bool? priceIncludesTax,
    String? uri,
    String? note,
    String? safetyDatasheet,
    String? technicalDatasheet,
  }) => Item3d(
    id: id,
    name: name ?? this.name,
    sku: sku ?? this.sku,
    manufacturer: manufacturer != null ? manufacturer() : this.manufacturer,
    packageSize: packageSize ?? this.packageSize,
    packagePrice: packagePrice ?? this.packagePrice,
    tax: tax ?? this.tax,
    priceIncludesTax: priceIncludesTax ?? this.priceIncludesTax,
    uri: uri ?? this.uri,
    note: note ?? this.note,
    safetyDatasheet: safetyDatasheet ?? this.safetyDatasheet,
    technicalDatasheet: technicalDatasheet ?? this.technicalDatasheet,
  );

  Json toJson() => {
    'id': id,
    'name': name,
    'sku': sku,
    if (manufacturer != null) 'manufacturer': manufacturer!.toJson(),
    'packageSize': packageSize,
    'packagePrice': packagePrice,
    'tax': tax,
    'priceIncludesTax': priceIncludesTax,
    'uri': uri,
    'note': note,
    'safetyDatasheet': safetyDatasheet,
    'technicalDatasheet': technicalDatasheet,
  };

  @override
  bool operator ==(Object other) => other is Item3d && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// An item used in a calculation, optionally linked to a file. Mirrors `Item3dUsage`.
@immutable
class Item3dUsage {
  const Item3dUsage({required this.id, this.item, this.quantity = 0, this.file, bool? linkedToFile})
    : linkedToFile = linkedToFile ?? file != null;

  factory Item3dUsage.fromJson(Json json) {
    final item = readObject(json, 'item');
    final file = readObject(json, 'file');
    return Item3dUsage(
      id: readId(json, 'id'),
      item: item == null ? null : Item3d.fromJson(item),
      quantity: readDouble(json, 'quantity'),
      file: file == null ? null : File3d.fromJson(file),
      linkedToFile: json['linkedToFile'] == null ? null : readBool(json, 'linkedToFile'),
    );
  }

  final String id;
  final Item3d? item;
  final double quantity;
  final File3d? file;

  /// Whether the item is billed per file (× file quantity). Defaults to `file != null`.
  final bool linkedToFile;

  Json toJson() => {
    'id': id,
    if (item != null) 'item': item!.toJson(),
    'quantity': quantity,
    if (file != null) 'file': file!.toJson(),
    'linkedToFile': linkedToFile,
  };
}

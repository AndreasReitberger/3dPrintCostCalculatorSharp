import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Default for the largest unpacked file of a 3MF archive: 512 MiB.
const defaultMaxUnpackedBytes = 512 * 1024 * 1024;

/// The files of a ZIP archive, unpacked one by one with a size limit, so a
/// small crafted archive cannot fill the memory.
class LimitedZip {
  LimitedZip(Uint8List bytes, {this.maxUnpackedBytes = defaultMaxUnpackedBytes})
    : files = [
        for (final file in ZipDecoder().decodeBytes(bytes).files)
          if (file.isFile) file,
      ];

  /// Largest size of one file; all files read together may have four times
  /// as much.
  final int maxUnpackedBytes;

  final List<ArchiveFile> files;

  var _total = 0;

  /// The content of [file], which is not kept in the archive.
  ///
  /// Throws a [FormatException] if it is too large. The size is the one the
  /// archive declares: `package:archive` stops at it while unpacking, so an
  /// archive that declares less than it holds fails too.
  Uint8List read(ArchiveFile file) {
    final size = file.size;
    if (size < 0 || size > maxUnpackedBytes || _total + size > 4 * maxUnpackedBytes) {
      throw const FormatException('The unpacked 3MF file is too large');
    }
    _total += size;
    final output = OutputMemoryStream(size: size);
    file.decompress(output);
    return output.getBytes();
  }
}

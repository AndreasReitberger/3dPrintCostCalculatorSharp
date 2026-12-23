/// Reads print time, filament usage and metadata from sliced files (text
/// G-code, Prusa binary G-code `.bgcode`, 3MF) and the meshes of model files
/// (STL, 3MF) with rough weight and print time estimates.
library;

export 'src/bgcode.dart' show isBgcode, parseBgcode;
export 'src/duration_parser.dart' show parseSlicerDuration;
export 'src/estimate.dart';
export 'src/gcode_header.dart' show parseGcodeBytes, slicerDisplayName;
export 'src/mesh.dart';
export 'src/simulator.dart' show GcodeSimulation, simulateGcode;
export 'src/sliced_file_info.dart';
export 'src/sliced_file_reader.dart';
export 'src/three_mf.dart' show isZip, parseThreeMf;
export 'src/unpack.dart' show defaultMaxUnpackedBytes;

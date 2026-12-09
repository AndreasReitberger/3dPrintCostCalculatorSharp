/// Reads print time, filament usage and metadata from sliced files: text
/// G-code, Prusa binary G-code (`.bgcode`) and 3MF.
library;

export 'src/bgcode.dart' show isBgcode, parseBgcode;
export 'src/duration_parser.dart' show parseSlicerDuration;
export 'src/gcode_header.dart' show parseGcodeBytes, slicerDisplayName;
export 'src/simulator.dart' show GcodeSimulation, simulateGcode;
export 'src/sliced_file_info.dart';
export 'src/sliced_file_reader.dart';
export 'src/three_mf.dart' show isZip, parseThreeMf;

# Dart packages

Pure Dart ports of the C# libraries in this repository, used by the Flutter
version of the 3D Print Cost Calculator.

| Package | Content |
| --- | --- |
| [`print3d_core`](packages/print3d_core) | Models and cost calculation (port of `3dPrintCalculatorLibrary.Core`) |
| [`print3d_gcode`](packages/print3d_gcode) | Print time, filament and thumbnail from G-code, binary G-code and 3MF; mesh volume of STL and 3MF |
| [`print3d_legacy`](packages/print3d_legacy) | Reads the data of the Xamarin.Forms app (backup file and Preferences) |

The folder is a [pub workspace](https://dart.dev/tools/pub/workspaces):

```sh
cd dart
dart pub get
dart analyze
dart test packages/print3d_core
dart test packages/print3d_gcode
dart test packages/print3d_legacy
```

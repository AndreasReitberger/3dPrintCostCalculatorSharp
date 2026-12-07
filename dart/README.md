# Dart packages

Pure Dart ports of the C# libraries in this repository, used by the Flutter
version of the 3D Print Cost Calculator.

| Package | Content |
| --- | --- |
| [`print3d_core`](packages/print3d_core) | Models and cost calculation (port of `3dPrintCalculatorLibrary.Core`) |

The folder is a [pub workspace](https://dart.dev/tools/pub/workspaces):

```sh
cd dart
dart pub get
dart analyze
dart test packages/print3d_core
```

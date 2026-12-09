## Unreleased

- `readMesh` for STL (binary, ASCII) and 3MF meshes with volume, surface,
  bounding box and triangles; `estimateMaterialVolume`, `estimateWeight` and
  `estimatePrintTime` for models that were not sliced yet.

- First version: `readSlicedFile` for text G-code, Prusa binary G-code and
  3MF of PrusaSlicer, SuperSlicer, OrcaSlicer, Bambu Studio, Cura, Creality
  Print, Simplify3D and ideaMaker, with `SlicedFileInfo` / `SlicedFilament`,
  PNG thumbnails and an optional move simulation (`simulateGcode`).

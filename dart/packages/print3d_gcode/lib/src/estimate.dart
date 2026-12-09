/// Rough estimates for models that were not sliced yet. They replace no
/// slicer: walls, infill pattern, supports and speeds change the real values.
library;

/// Default infill share (0–1) for [estimateMaterialVolume].
const defaultInfill = 0.15;

/// Default share (0–1) of a model's volume taken by solid walls, top and
/// bottom layers. Fits small and medium parts with 2–3 perimeters (the
/// calibration cube of PrusaSlicer: 3.49 estimated, 3.54 cm³ sliced); large
/// parts have a smaller share, thin parts a larger one.
const defaultWallShare = 0.35;

/// Default material throughput of a printer in cm³ per hour, for
/// [estimatePrintTime]. Measured on a Prusa XL with 0.4 mm nozzle and
/// default profiles (3.54 cm³ in 22 minutes); fast printers reach 20–30.
const defaultThroughputCm3PerHour = 10.0;

/// Material in cm³ for a model of [modelVolumeCm3]: the walls are solid,
/// the rest is filled with [infill] (both shares from 0 to 1).
double estimateMaterialVolume(
  double modelVolumeCm3, {
  double infill = defaultInfill,
  double wallShare = defaultWallShare,
}) {
  final walls = wallShare.clamp(0.0, 1.0);
  final fill = infill.clamp(0.0, 1.0);
  return modelVolumeCm3 * (walls + (1 - walls) * fill);
}

/// Weight in g of [materialVolumeCm3] of a material with [density] in g/cm³.
double estimateWeight(double materialVolumeCm3, {required double density}) => materialVolumeCm3 * density;

/// Print time in hours for [materialVolumeCm3] at a printer's average
/// throughput.
double estimatePrintTime(double materialVolumeCm3, {double throughputCm3PerHour = defaultThroughputCm3PerHour}) =>
    throughputCm3PerHour <= 0 ? 0 : materialVolumeCm3 / throughputCm3PerHour;

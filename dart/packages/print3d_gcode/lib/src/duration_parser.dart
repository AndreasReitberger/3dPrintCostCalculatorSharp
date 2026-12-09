final _clock = RegExp(r'^(?:(\d+):)?(\d{1,2}):(\d{2})(?:\.\d+)?$');
final _unit = RegExp(
  r'(\d+(?:\.\d+)?)\s*(days?|d|hours?|hrs?|h|minutes?|mins?|m|seconds?|secs?|s)\b',
  caseSensitive: false,
);
final _number = RegExp(r'^\d+(?:\.\d+)?$');

/// Reads the durations slicers write: `1d 2h 3m 4s`, `1h 2m`, `45s`,
/// `1 hours 2 minutes`, `01:02:03` and plain seconds (`3723`, `3723.5`).
Duration? parseSlicerDuration(String text) {
  final value = text.trim();
  if (value.isEmpty) return null;
  if (_number.hasMatch(value)) {
    return Duration(milliseconds: (double.parse(value) * 1000).round());
  }
  final clock = _clock.firstMatch(value);
  if (clock != null) {
    final h = int.parse(clock.group(1) ?? '0');
    final m = int.parse(clock.group(2)!);
    final s = int.parse(clock.group(3)!);
    return Duration(hours: h, minutes: m, seconds: s);
  }
  var seconds = 0.0;
  var found = false;
  for (final match in _unit.allMatches(value)) {
    found = true;
    final amount = double.parse(match.group(1)!);
    final unit = match.group(2)!.toLowerCase();
    seconds +=
        amount *
        switch (unit[0]) {
          'd' => 86400,
          'h' => 3600,
          'm' => 60,
          _ => 1,
        };
  }
  return found ? Duration(milliseconds: (seconds * 1000).round()) : null;
}

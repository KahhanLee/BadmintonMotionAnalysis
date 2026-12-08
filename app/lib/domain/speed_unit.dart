/// Unit for swing and shuttle speeds (Settings, plan F12).
enum SpeedUnit {
  kmh('km/h'),
  mph('mph');

  const SpeedUnit(this.label);

  final String label;

  static const _kmPerMile = 1.609344;

  /// Converts a km/h value to this unit.
  double fromKmh(double kmh) => switch (this) {
    SpeedUnit.kmh => kmh,
    SpeedUnit.mph => kmh / _kmPerMile,
  };

  /// Whole-number value in this unit, e.g. 268 km/h → "167" in mph.
  String format(double kmh) => fromKmh(kmh).round().toString();

  /// Value with unit, e.g. "268 km/h".
  String formatWithUnit(double kmh) => '${format(kmh)} $label';
}

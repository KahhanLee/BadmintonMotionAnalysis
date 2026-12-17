import 'dart:math' as math;

/// A colour, 0 to 255 per channel.
typedef PartColour = ({double r, double g, double b});

/// What a person looks like: the colour of their hair, shirt, shorts, shins,
/// shoes and upper arms. Partners wear the same shirt, but often differ in the
/// rest (long tights, other shoes, no sleeves).
class PlayerLook {
  const PlayerLook(this.parts);

  /// Reads [partCount] × (r, g, b) from [data]; -1 means not visible.
  factory PlayerLook.fromList(List<double> data, int start) => PlayerLook([
    for (var i = start; i < start + partCount * 3; i += 3)
      data[i] < 0 ? null : (r: data[i], g: data[i + 1], b: data[i + 2]),
  ]);

  static const partCount = 6;

  /// How much each part counts. The shirt is the biggest and steadiest, the
  /// shins tell partners apart, hair and shoes are only a few pixels.
  static const _weights = [0.5, 2.0, 1.0, 1.5, 0.7, 1.0];

  /// One part can't count for more than this, e.g. a shoe behind a racket.
  static const _mostPerPart = 150.0;

  /// Measured on broadcast doubles: the same player mostly stays under 60,
  /// opponents are above 100, partners in between.
  static const verySame = 35.0;
  static const same = 65.0;
  static const surelyOther = 95.0;

  /// Hair, shirt, shorts, shins, shoes, upper arms.
  final List<PartColour?> parts;

  /// Weighted colour distance, or null when no part can be compared.
  double? differenceFrom(PlayerLook other) {
    var total = 0.0, weights = 0.0;
    for (var i = 0; i < partCount; i++) {
      final a = parts[i], b = other.parts[i];
      if (a == null || b == null) continue;
      final r = a.r - b.r, g = a.g - b.g, blue = a.b - b.b;
      final distance = math.sqrt(r * r + g * g + blue * blue);
      total += _weights[i] * math.min(distance, _mostPerPart);
      weights += _weights[i];
    }
    return weights == 0 ? null : total / weights;
  }

  /// The middle value of every part, so a few wrong sightings don't count.
  static PlayerLook median(List<PlayerLook> looks) => PlayerLook([
    for (var i = 0; i < partCount; i++)
      _medianColour([for (final look in looks) ?look.parts[i]]),
  ]);

  static PartColour? _medianColour(List<PartColour> colours) {
    if (colours.isEmpty) return null;
    double middle(Iterable<double> values) =>
        (values.toList()..sort())[colours.length ~/ 2];
    return (
      r: middle(colours.map((c) => c.r)),
      g: middle(colours.map((c) => c.g)),
      b: middle(colours.map((c) => c.b)),
    );
  }
}

/// Learns what one person looks like, from sightings spread over time: in a
/// few frames in a row they may all be half hidden by someone else.
class LookMemory {
  static const _enough = 6, _most = 15;
  static const _spacing = Duration(milliseconds: 180);

  final _sightings = <PlayerLook>[];
  PlayerLook? _look;
  Duration? _lastAt;

  bool get isReady => _look != null;

  void learn(PlayerLook? seen, Duration at) {
    final last = _lastAt;
    if (seen == null || seen.parts.every((part) => part == null)) return;
    if (last != null && at >= last && at - last < _spacing) return;
    _lastAt = at;
    _sightings.add(seen);
    if (_sightings.length > _most) _sightings.removeAt(0);
    if (_sightings.length >= _enough) _look = PlayerLook.median(_sightings);
  }

  /// Makes do with the sightings so far, when there won't be more soon.
  void settle() {
    if (_look == null && _sightings.isNotEmpty) {
      _look = PlayerLook.median(_sightings);
    }
  }

  /// Null while the look isn't known yet, or [seen] can't be compared.
  double? differenceFrom(PlayerLook? seen) =>
      seen == null ? null : _look?.differenceFrom(seen);

  void reset() {
    _sightings.clear();
    _look = _lastAt = null;
  }
}

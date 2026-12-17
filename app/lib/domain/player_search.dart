import 'package:shuttlesense/domain/tracked_body.dart';

/// Looks for the player piece by piece: when the user hasn't tapped anyone,
/// and when a known player was lost (a camera cut, or hidden for a while).
class PlayerSearch {
  /// In the whole picture only someone this big (in picture heights) counts:
  /// the small people in it may be umpires and spectators.
  static const nearPlayer = 0.45;

  /// First the whole picture (a webcam), then closer looks at the near half
  /// of the court, left to right.
  static const _size = 0.65, _height = 0.62;
  static const _across = [0.3, 0.5, 0.7];

  /// For a player whose look is known there is no need for a close look at
  /// everyone: two bigger pieces cover the near court sooner.
  static const _quickSize = 0.9;
  static const _quickAcross = [0.36, 0.64];

  /// Frames per place. The model first looks where people were in the last
  /// picture, so it needs a few frames to see what's new.
  static const _framesPerPlace = 3;

  /// The places left to look at, in order: a position across the picture, or
  /// null for the whole picture.
  static const List<double?> _everywhere = [null, ..._across];
  List<double?> _places = _everywhere;
  int _place = 0;
  int _frames = 0;

  /// Of the picture: width ÷ height.
  double aspectRatio = 1;

  TrackedBody? _best;
  double _bestRating = double.negativeInfinity;

  /// The part of the picture to show the model next; null = all of it.
  PictureArea? get area => switch (_places[_place]) {
    null => null,
    final x => PictureArea(
      x: x * aspectRatio,
      y: _height,
      size: _places.length == _quickAcross.length ? _quickSize : _size,
    ),
  };

  /// Takes the people found in [area]. Returns the one with the highest
  /// [rating] (null = surely not the player) once every place has been looked
  /// at, or sooner when someone is near the camera or rated [enough].
  ///
  /// Without a [rating] the most likely player wins: the camera stands behind
  /// the near court, so they are big and not at the edge, where umpires and
  /// photographers sit.
  TrackedBody? look(
    List<TrackedBody?> bodies, {
    double? Function(TrackedBody body)? rating,
    double enough = double.infinity,
  }) {
    final everything = _places[_place] == null;
    for (final body in bodies.nonNulls) {
      if (everything && body.size < nearPlayer) continue;
      final rated = rating == null ? _promise(body) : rating(body);
      if (rated != null && rated > _bestRating) {
        _best = body;
        _bestRating = rated;
      }
    }
    _frames++;
    if (_frames < _framesPerPlace) return null;
    _frames = 0;
    final done =
        _place == _places.length - 1 ||
        (everything && _best != null) ||
        _bestRating >= enough;
    if (!done) {
      _place++;
      return null;
    }
    final found = _best;
    _restart();
    return found;
  }

  /// Starts over. For a player last seen at [lastX] on the court, it starts
  /// there and skips the whole picture, where they are too small.
  void reset({double? lastX}) {
    _places = lastX == null ? _everywhere : _nearestFirst(lastX);
    _restart();
  }

  List<double?> _nearestFirst(double lastX) {
    double away(double x) => (x * aspectRatio - lastX).abs();
    return <double>[..._quickAcross]
      ..sort((a, b) => away(a).compareTo(away(b)));
  }

  void _restart() {
    _place = 0;
    _frames = 0;
    _best = null;
    _bestRating = double.negativeInfinity;
  }

  double _promise(TrackedBody body) =>
      body.size * (1 - (body.x / aspectRatio - 0.5).abs());
}

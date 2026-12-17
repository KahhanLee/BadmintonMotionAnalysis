import 'package:shuttlesense/domain/tracked_body.dart';

/// People known not to be the player. When the partner hides the player, the
/// partner isn't mistaken for them.
class OtherPeople {
  /// How far someone may move between two looks, in body sizes.
  static const _moves = 0.35;
  static const _forgetAfter = Duration(milliseconds: 500);

  List<({TrackedBody body, Duration at})> _people = const [];

  bool includes(TrackedBody body) => _people.any((p) => _near(body, p.body));

  /// Someone seen at the same time as the [player] is another person. So is
  /// someone further than [limit] from where a missing player is [expected],
  /// unless the player can be told by their look ([hasLook]).
  void remember(
    Iterable<TrackedBody> bodies, {
    required TrackedBody? player,
    required TrackedBody expected,
    required double limit,
    required bool hasLook,
    required Duration at,
  }) {
    final me = player ?? expected;
    bool isOther(TrackedBody b) {
      if (player == null && includes(b)) return true;
      return b.distanceTo(me.x, me.y) > limit && (player != null || !hasLook);
    }

    _update(bodies.where(isOther).toList(), at);
  }

  /// Notes who was [seen] besides the player, and forgets people who left.
  void _update(Iterable<TrackedBody> seen, Duration at) {
    final now = [for (final body in seen) (body: body, at: at)];
    _people = [
      ...now,
      ..._people.where(
        (old) =>
            at - old.at <= _forgetAfter &&
            !now.any((p) => _near(p.body, old.body)),
      ),
    ];
  }

  void clear() => _people = const [];

  static bool _near(TrackedBody a, TrackedBody b) =>
      a.distanceTo(b.x, b.y) < b.size * _moves;
}

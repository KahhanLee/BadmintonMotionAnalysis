import 'dart:math' as math;

import 'package:shuttlesense/domain/player_look.dart';
import 'package:shuttlesense/domain/tracked_body.dart';

/// Tells the player from everyone else, also from a partner in the same
/// shirt: it learns both, and asks who a person looks like more.
class PlayerIdentity {
  static const _doubtSmoothing = 0.25;

  /// Someone this far away (in body sizes) doesn't overlap the player, so
  /// their colours are their own.
  static const _apart = 0.5;

  final _player = LookMemory();
  final _partner = LookMemory();

  /// How different the followed person has looked lately, smoothed.
  double _doubt = 0;

  /// The most someone may differ from the player.
  double _limit = PlayerLook.same;

  bool get isKnown => _player.isReady;
  bool get knowsPartner => _partner.isReady;

  /// How different someone is from the player. Above the limit for
  /// anyone who looks more like the partner. Null when it can't be told.
  double? differenceFrom(TrackedBody body) {
    final player = _player.differenceFrom(body.look);
    final partner = _partner.differenceFrom(body.look);
    if (player == null || partner == null) return player;
    return math.max(player, _limit + player - partner);
  }

  /// True as well while the look isn't known.
  bool looksRight(TrackedBody body) => (differenceFrom(body) ?? 0) <= _limit;

  bool looksWrong(TrackedBody body) =>
      (differenceFrom(body) ?? 0) > PlayerLook.surelyOther;

  /// Less strict from now on, until the followed person looks right again. For
  /// a player who stays lost: their look may have been learned while someone
  /// half hid them. Opponents are still refused.
  void relax() => _limit = PlayerLook.surelyOther;

  /// The player was lost. When there was no time to learn their look, the few
  /// sightings so far must do.
  void playerLost() {
    if (isKnown) return;
    _player.settle();
    relax();
  }

  /// Someone was found to be the player, after a tap or a search.
  void start(TrackedBody body) => _doubt = differenceFrom(body) ?? 0;

  /// Whether the [followed] person has looked different for a while, or one of
  /// the [others] in view has looked more like the player. One odd frame is
  /// normal, e.g. an arm in front of the shirt.
  bool isSomeoneElse(TrackedBody followed, List<TrackedBody> others) {
    final difference = _comparedWith(others, followed);
    if (difference == null) return false;
    _doubt += (difference - _doubt) * _doubtSmoothing;
    if (_doubt < PlayerLook.same) _limit = PlayerLook.same;
    return _doubt > _limit;
  }

  /// Learns the [followed] person when nobody is close to them, and whoever
  /// stands apart from them as a possible partner.
  void learn(
    TrackedBody followed,
    List<TrackedBody> others, {
    required bool alone,
    required Duration at,
  }) {
    final difference = _comparedWith(others, followed) ?? 0;
    // Perhaps the wrong person: don't learn them as the player.
    if (difference > _limit) return;
    for (final other in others) {
      final distance = other.distanceTo(followed.x, followed.y);
      if (isKnown && distance > followed.size * _apart && !looksWrong(other)) {
        _partner.learn(other.look, at);
      }
    }
    if (alone) _player.learn(followed.look, at);
  }

  double? _comparedWith(List<TrackedBody> others, TrackedBody followed) {
    final own = differenceFrom(followed);
    if (own == null) return null;
    final best = others.map(differenceFrom).nonNulls.fold(own, math.min);
    return best < own ? math.max(own, _limit + own - best) : own;
  }

  void reset() {
    _player.reset();
    _partner.reset();
    _doubt = 0;
    _limit = PlayerLook.same;
  }
}

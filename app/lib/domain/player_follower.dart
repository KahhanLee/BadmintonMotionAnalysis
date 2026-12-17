import 'dart:math' as math;

import 'package:shuttlesense/domain/other_people.dart';
import 'package:shuttlesense/domain/player_identity.dart';
import 'package:shuttlesense/domain/player_look.dart';
import 'package:shuttlesense/domain/player_search.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/domain/pose_metrics.dart';
import 'package:shuttlesense/domain/tracked_body.dart';

/// What the follower is doing, so the screen can tell the user.
enum FollowState {
  /// Nobody is followed yet.
  searching,
  following,

  /// The player isn't where they should be. Nobody else takes over.
  lost,
}

/// Follows one player among many (doubles partners, opponents, umpires,
/// photographers).
///
/// The pose model shrinks the whole picture before it looks for people, so a
/// player filling a quarter of the height is nearly invisible to it, and it
/// may lock onto anyone. So the follower only shows the model the [area]
/// around the player. It accepts a pose only when it is about where the
/// player should be, about as big, and doesn't look like someone else. While
/// the player is alone it learns their look. A lost player is searched for by
/// that look, so nobody else takes over, not even after a camera cut.
class PlayerFollower {
  PlayerFollower();

  /// How long an automatically chosen player may be lost before anyone else
  /// can be chosen: longer when their look is known. A player the user tapped
  /// is waited for.
  static const giveUpAfter = Duration(seconds: 2);
  static const giveUpKnownAfter = Duration(seconds: 10);

  /// How long to wait for a lost player in the same place, before looking on
  /// the rest of the court.
  static const waitHere = Duration(milliseconds: 400);

  /// After this long, the look doesn't have to fit so well any more.
  static const _relaxAfter = Duration(seconds: 3);

  /// Side of the area, in body sizes: room for a lunge and a raised racket
  /// arm, with few other people in it.
  static const _areaPerBody = 2.0;
  static const _lostAreaPerBody = 2.8;
  static const _widePerBody = 3.2;

  /// A player this big (in picture heights) is clear enough in the whole
  /// picture, e.g. in front of a webcam. Two limits, so a player in between
  /// doesn't flip back and forth.
  static const _bigFrom = 0.6, _bigUntil = PlayerSearch.nearPlayer;

  /// Limits for "the same person": how far from the expected place, in body
  /// sizes (more when more time has passed), and how much bigger or smaller.
  static const _miss = 0.1;
  static const _missPerSecond = 1.3;
  static const _mostMiss = 1.1;
  static const _maxSizeChange = 1.6;

  /// After the player was found, the model keeps looking for several people
  /// for this many good frames, which also teaches their look.
  static const _framesToTrust = 8;

  /// Someone this close (in body sizes) could be mistaken for the player,
  /// so the model must see both to tell them apart.
  static const _closeBy = 0.9;

  /// How often to check whether someone is close by.
  static const _checkEvery = Duration(milliseconds: 400);

  /// The same, until the player's look is known.
  static const _learnEvery = Duration(milliseconds: 200);

  static const _sizeSmoothing = 0.1;
  static const _speedSmoothing = 0.4;

  /// Body size assumed around a tap until the model has seen the player.
  static const _tapBodySize = 0.3;

  final _identity = PlayerIdentity();
  final _others = OtherPeople();
  final _search = PlayerSearch();

  TrackedBody? _body;
  Duration? _seenAt;
  double _speedX = 0, _speedY = 0;
  PictureArea? _area;

  /// Where the player should be right now: a tap, or a find by [_search].
  ({double x, double y})? _target;
  Duration? _targetSince;

  bool _chosenByUser = false;
  bool _big = false;
  bool _missing = false;
  bool _searching = false;
  int _goodFrames = 0;

  bool _someoneClose = false;
  bool _checkDue = false;
  Duration? _checkedAt;

  FollowState get state => _missing
      ? FollowState.lost
      : _body == null || _target != null
      ? FollowState.searching
      : FollowState.following;

  /// Whether the model should look for several people and their colours,
  /// which is slower: true until the player is found and steady, while
  /// someone is close by, and now and then to check for that.
  bool get needsSeveralPoses =>
      state != FollowState.following ||
      _goodFrames < _framesToTrust ||
      _someoneClose ||
      _checkDue;

  /// The part of the picture to show the model next; null = all of it.
  PictureArea? get area {
    final body = _body, tight = _area;
    final wide = _looksForPartner && body != null && tight != null;
    if (!wide) return tight;
    return PictureArea(x: tight.x, y: tight.y, size: body.size * _widePerBody);
  }

  /// Now and then the model sees a wider area, to learn the partner's look.
  bool get _looksForPartner =>
      _checkDue &&
      !_someoneClose &&
      !_identity.knowsPartner &&
      _goodFrames >= _framesToTrust &&
      state == FollowState.following;

  /// Follows whoever is at this point of the picture ([x] and [y] from 0 to
  /// 1) from now on.
  void choose(double x, double y, {required double aspectRatio}) {
    reset();
    _chosenByUser = true;
    _lookAround(TrackedBody(x * aspectRatio, y, _tapBodySize));
  }

  /// Forgets the player, e.g. when another video starts.
  void reset() {
    _identity.reset();
    _others.clear();
    _search.reset();
    _body = _seenAt = _area = _target = _targetSince = _checkedAt = null;
    _speedX = _speedY = 0;
    _chosenByUser = _big = _missing = _searching = false;
    _someoneClose = _checkDue = false;
    _goodFrames = 0;
  }

  /// Picks the player among the [poses] found in [area], or returns null
  /// when they aren't there. [looks] are the colours of the same people, when
  /// they were read.
  int? select(
    List<List<PoseLandmark>> poses, {
    required Duration at,
    required double aspectRatio,
    List<PlayerLook?>? looks,
  }) {
    final bodies = [
      for (final (i, pose) in poses.indexed)
        TrackedBody.of(pose, aspectRatio, look: looks?[i]),
    ];
    _search.aspectRatio = aspectRatio;
    if (_target case final target?) return _findAt(target, bodies, at);
    final body = _body;
    if (body == null) {
      final best = _search.look(bodies);
      _area = _search.area;
      if (best != null) _lookAround(best);
      return _hipsHidden(poses, bodies, aspectRatio);
    }
    if (_searching) {
      _searchByLook(body, bodies, at);
      return null;
    }
    return _follow(body, bodies, at);
  }

  /// Looks for someone at [place] from the next frame on.
  void _lookAround(TrackedBody place) {
    _target = (x: place.x, y: place.y);
    _targetSince = null;
    _area = _around(place, _areaPerBody);
  }

  int? _findAt(
    ({double x, double y}) target,
    List<TrackedBody?> bodies,
    Duration at,
  ) {
    final found = _closest(bodies, (b) {
      final distance = b.distanceTo(target.x, target.y) / b.size;
      return distance <= 0.8 && _identity.looksRight(b) ? distance : null;
    });
    if (found == null) {
      final since = _targetSince ??= at;
      if (at >= since && at - since <= waitHere) return null;
      _target = null;
      // A tap on the empty court, or a find that was gone again.
      _identity.isKnown ? _startSearch() : reset();
      return null;
    }
    _target = null;
    _start(bodies[found]!, at);
    return found;
  }

  int? _follow(TrackedBody body, List<TrackedBody?> bodies, Duration at) {
    final seconds = _secondsSince(at);
    final expected = body.moved(_speedX * seconds, _speedY * seconds);
    final limit = body.size * _allowedMiss(at);
    final found = _closest(bodies, (b) => _cost(b, expected, limit));
    _others.remember(
      bodies.nonNulls,
      player: found == null ? null : bodies[found],
      expected: expected,
      limit: limit,
      hasLook: _identity.isKnown,
      at: at,
    );
    if (found == null) {
      _lose(body, at);
      return null;
    }
    final now = bodies[found]!;
    final others = [
      for (final b in bodies.nonNulls)
        if (b != now && _sizeFits(b, body)) b,
    ];
    if (_identity.isSomeoneElse(now, others)) {
      _lose(body, at);
      _startSearch();
      return null;
    }
    _checkCompany(bodies, now, at);
    if (_checkedAt == at && !_missing) {
      _identity.learn(now, others, alone: !_someoneClose, at: at);
    }
    _see(now, at, seconds);
    return found;
  }

  /// How unlikely it is that [b] is the player, or null when it can't be.
  double? _cost(TrackedBody b, TrackedBody expected, double limit) {
    final distance = b.distanceTo(expected.x, expected.y) / limit;
    if (distance > 1 || !_sizeFits(b, expected)) return null;
    final known = _identity.knowsPartner;
    final accepted = _missing
        ? _identity.looksRight(b) && (known || !_others.includes(b))
        : !_identity.looksWrong(b);
    if (!accepted) return null;
    return distance + (_identity.differenceFrom(b) ?? 0) / PlayerLook.same;
  }

  /// The player isn't where they were: a camera cut, or they were hidden.
  /// Looks over the near court for someone with their look.
  void _searchByLook(TrackedBody body, List<TrackedBody?> bodies, Duration at) {
    final best = _search.look(
      bodies,
      enough: -PlayerLook.verySame,
      rating: (b) {
        final difference = _identity.differenceFrom(b);
        final fits =
            difference != null && _identity.looksRight(b) && _sizeFits(b, body);
        return fits ? -difference : null;
      },
    );
    _area = _search.area;
    if (best != null) {
      _searching = false;
      _lookAround(best);
    } else {
      _giveUpIfTooLong(at);
    }
  }

  void _startSearch() {
    _searching = true;
    _search.reset(lastX: _big ? null : _body!.x);
    _area = _search.area;
  }

  bool _sizeFits(TrackedBody b, TrackedBody body) =>
      b.size < body.size * _maxSizeChange &&
      b.size > body.size / _maxSizeChange;

  void _checkCompany(
    List<TrackedBody?> bodies,
    TrackedBody player,
    Duration at,
  ) {
    if (needsSeveralPoses) {
      _someoneClose = bodies.nonNulls.any(
        (other) =>
            other != player &&
            other.distanceTo(player.x, player.y) < player.size * _closeBy,
      );
      _checkedAt = at;
    }
    final checked = _checkedAt;
    final every = _identity.isKnown ? _checkEvery : _learnEvery;
    _checkDue = checked == null || at - checked >= every;
  }

  /// Close to a webcam the hips are below the picture. Such a person can't
  /// be followed, but their skeleton is shown so they see to move back.
  static int? _hipsHidden(
    List<List<PoseLandmark>> poses,
    List<TrackedBody?> bodies,
    double aspectRatio,
  ) => bodies.every((body) => body == null)
      ? PoseSelection.largest(poses, aspectRatio: aspectRatio)
      : null;

  void _start(TrackedBody body, Duration at) {
    _body = body;
    _seenAt = at;
    _speedX = _speedY = 0;
    _identity.start(body);
    _missing = _searching = false;
    _goodFrames = 0;
    _area = _around(body, _areaPerBody);
  }

  void _see(TrackedBody now, Duration at, double seconds) {
    final before = _body!;
    if (seconds > 0 && !_missing) {
      _speedX += ((now.x - before.x) / seconds - _speedX) * _speedSmoothing;
      _speedY += ((now.y - before.y) / seconds - _speedY) * _speedSmoothing;
    } else {
      _speedX = _speedY = 0;
    }
    final size = before.size + (now.size - before.size) * _sizeSmoothing;
    final body = TrackedBody(now.x, now.y, size);
    _body = body;
    _seenAt = at;
    // The area moves with the player every frame, so they stay still inside
    // it. The model looks for them where they were in the last picture; an
    // area that jumps makes it draw half of one person and half of another.
    _area = _around(body, _areaPerBody);
    _goodFrames++;
    _missing = false;
  }

  void _lose(TrackedBody body, Duration at) {
    if (!_missing) {
      _missing = true;
      _goodFrames = 0;
      _identity.playerLost();
      _area = _around(body, _lostAreaPerBody);
    }
    if (_identity.isKnown && at - _seenAt! > waitHere) _startSearch();
    _giveUpIfTooLong(at);
  }

  void _giveUpIfTooLong(Duration at) {
    final lostFor = at - _seenAt!;
    if (lostFor > _relaxAfter) _identity.relax();
    if (_chosenByUser) return;
    final patience = _identity.isKnown ? giveUpKnownAfter : giveUpAfter;
    if (lostFor < Duration.zero || lostFor > patience) reset();
  }

  /// Time since the player was last seen. Zero once lost: after that, the
  /// old speed says nothing about where they are.
  double _secondsSince(Duration at) {
    final seen = _seenAt;
    if (seen == null || _missing || at <= seen) return 0;
    return (at - seen).inMicroseconds / Duration.microsecondsPerSecond;
  }

  double _allowedMiss(Duration at) {
    final seen = _seenAt;
    if (seen == null || at <= seen) return _miss;
    final seconds = (at - seen).inMicroseconds / Duration.microsecondsPerSecond;
    return math.min(_miss + _missPerSecond * seconds, _mostMiss);
  }

  PictureArea? _around(TrackedBody body, double perBody) {
    _big = body.size > (_big ? _bigUntil : _bigFrom);
    if (_big) return null;
    return PictureArea(x: body.x, y: body.y, size: body.size * perBody);
  }

  /// The person with the lowest [cost]; null cost = not accepted.
  static int? _closest(
    List<TrackedBody?> bodies,
    double? Function(TrackedBody body) cost,
  ) {
    int? best;
    var lowest = double.infinity;
    for (final (i, body) in bodies.indexed) {
      final found = body == null ? null : cost(body);
      if (found == null || found >= lowest) continue;
      best = i;
      lowest = found;
    }
    return best;
  }
}

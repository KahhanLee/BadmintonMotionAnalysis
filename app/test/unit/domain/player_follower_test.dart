import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:shuttlesense/domain/player_follower.dart';
import 'package:shuttlesense/domain/player_look.dart';
import 'package:shuttlesense/domain/pose.dart';

import '../../helpers/synthetic_body.dart';

const _wide = 16 / 9;

/// A standing person with the hips at ([x], [y]), in picture heights.
/// [scale] 1 is a near player of about 0.28 picture heights.
List<PoseLandmark> _person(double x, double y, {double scale = 1}) {
  final body = syntheticBody(at: Duration.zero).landmarks;
  final size = 0.5 * scale;
  return [
    for (final p in body)
      PoseLandmark(
        (x + (p.x - 0.5) * size) / _wide,
        y + (p.y - 0.5) * size,
        visibility: p.visibility,
      ),
  ];
}

/// Hair, shirt, shorts, shins, shoes and arms in shades of grey.
PlayerLook _look(double shirt, double shins) => PlayerLook([
  for (final grey in [20.0, shirt, shirt, shins, 120.0, 90.0])
    (r: grey, g: grey, b: grey),
]);

final _player = _look(230, 180);
final _partner = _look(230, 20); // Same shirt, long black tights.
final _opponent = _look(30, 60);

/// Frames one look around the picture takes.
const _searchFrames = 12;

/// Feeds frames at 15 FPS.
class _Video {
  final follower = PlayerFollower();
  int _frame = 0;

  int? show(List<List<PoseLandmark>> people, [List<PlayerLook>? looks]) =>
      follower.select(
        people,
        looks: looks,
        at: frameTime(_frame++, fps: 15),
        aspectRatio: _wide,
      );

  void tap(double x, double y) =>
      follower.choose(x / _wide, y, aspectRatio: _wide);

  void showFor(
    int frames,
    List<List<PoseLandmark>> people, [
    List<PlayerLook>? looks,
  ]) {
    for (var i = 0; i < frames; i++) {
      show(people, looks);
    }
  }
}

void main() {
  group('PlayerFollower', () {
    test('follows the tapped player, not the biggest person', () {
      final video = _Video()..tap(0.5, 0.6);
      final tapped = _person(0.5, 0.6);

      expect(video.show([_person(1.2, 0.7, scale: 1.4), tapped]), 1);
      expect(video.follower.state, FollowState.following);
      expect(video.follower.area!.x, closeTo(0.5, 0.01));
    });

    test('without a tap it finds the near player, not the umpire', () {
      final video = _Video();
      final people = [_person(0.1, 0.5, scale: 1.1), _person(0.9, 0.7)];

      video.showFor(_searchFrames, people);

      expect(video.show(people), 1);
    });

    test('small people in the whole picture are not followed', () {
      final video = _Video();
      final umpire = _person(1.6, 0.5, scale: 0.7);
      for (var i = 0; i < 60; i++) {
        // The umpire isn't in the closer looks at the court.
        video.show(video.follower.area == null ? [umpire] : []);
        expect(video.follower.state, FollowState.searching);
      }
    });

    test('keeps the player in the middle of the area while they run', () {
      final video = _Video()..tap(0.5, 0.6);
      for (var i = 0; i < 20; i++) {
        final x = 0.5 + i * 0.015;
        expect(video.show([_person(x, 0.6)]), 0, reason: 'frame $i');
        expect(video.follower.area!.x, closeTo(x, 0.001));
      }
    });

    test('keeps the right player when two cross', () {
      final video = _Video()..tap(0.5, 0.6);
      for (var i = 0; i < 30; i++) {
        final player = _person(0.5 + i * 0.015, 0.6);
        final partner = _person(0.95 - i * 0.015, 0.68);
        expect(video.show([partner, player]), 1, reason: 'frame $i');
      }
    });

    test('a player hidden by their partner is lost, not swapped', () {
      final video = _Video()..tap(0.5, 0.6);
      final partner = _person(0.6, 0.62);
      video.showFor(5, [_person(0.5, 0.6), partner]);

      // Only the partner can be seen for half a second.
      for (var i = 0; i < 7; i++) {
        expect(video.show([partner]), isNull);
        expect(video.follower.state, FollowState.lost);
      }

      expect(video.show([partner, _person(0.48, 0.6)]), 1);
      expect(video.follower.state, FollowState.following);
    });

    test('never jumps to a small opponent or someone off the court', () {
      final video = _Video()..tap(0.5, 0.6);
      video.showFor(5, [_person(0.5, 0.6)]);

      final others = [_person(0.5, 0.45, scale: 0.5), _person(1.6, 0.6)];
      for (var i = 0; i < 60; i++) {
        expect(video.show(others), isNull);
      }
      expect(video.follower.state, FollowState.lost);
    });

    test('finds the player again after a short miss', () {
      final video = _Video()..tap(0.5, 0.6);
      video
        ..showFor(5, [_person(0.5, 0.6)])
        ..showFor(6, []);

      expect(video.show([_person(0.58, 0.6)]), 0);
    });

    test('searches again when an unchosen player stays away', () {
      final video = _Video()
        ..showFor(_searchFrames + 2, [_person(0.5, 0.6)])
        ..showFor(40, []);

      expect(video.follower.state, FollowState.searching);
    });

    test('gives up on a tap where nobody is', () {
      final video = _Video()..tap(0.2, 0.2);
      final player = _person(1, 0.6);

      video.showFor(40 + _searchFrames, [player]);

      expect(video.show([player]), 0);
    });

    test('looks for one person when the player is alone', () {
      final video = _Video()..tap(0.5, 0.6);
      expect(video.follower.needsSeveralPoses, isTrue);

      video.showFor(10, [_person(0.5, 0.6)]);

      expect(video.follower.needsSeveralPoses, isFalse);
    });

    test('looks for several people while someone is close by', () {
      final video = _Video()..tap(0.5, 0.6);
      video.showFor(20, [_person(0.5, 0.6), _person(0.65, 0.6)]);

      expect(video.follower.needsSeveralPoses, isTrue);
    });

    test('a big player is followed in the whole picture', () {
      final video = _Video();
      final near = _person(0.9, 0.5, scale: 2.6);

      video.showFor(6, [near]);

      expect(video.follower.state, FollowState.following);
      expect(video.follower.area, isNull);
    });

    test('shows a person whose hips are below the picture', () {
      final hidden = [
        for (final (i, p) in _person(0.9, 0.9, scale: 1.8).indexed)
          i >= PoseIndex.leftHip ? PoseLandmark(p.x, p.y, visibility: 0) : p,
      ];

      expect(_Video().show([hidden]), 0);
    });
  });

  group('PlayerFollower knows what the player looks like', () {
    // A tapped player who was alone long enough to learn their look.
    _Video known() => _Video()
      ..tap(0.5, 0.6)
      ..showFor(30, [_person(0.5, 0.6)], [_player]);

    test('an opponent in the same place after a camera cut is ignored', () {
      final video = known();
      for (var i = 0; i < 150; i++) {
        expect(video.show([_person(0.5, 0.6)], [_opponent]), isNull);
        expect(video.follower.state, FollowState.lost);
      }
    });

    test('finds the player elsewhere on the court after a camera cut', () {
      final video = known();
      final people = [_person(0.5, 0.6), _person(1.2, 0.65)];
      video.showFor(40, people, [_opponent, _player]);

      expect(video.show(people, [_opponent, _player]), 1);
      expect(video.follower.state, FollowState.following);
    });

    // The same, with a partner on the other side of the court.
    _Video knownWithPartner() => _Video()
      ..tap(0.5, 0.6)
      ..showFor(
        80,
        [_person(0.5, 0.6), _person(0.9, 0.6)],
        [_player, _partner],
      );

    test('finds a player again who was lost right after the tap', () {
      final video = _Video()..tap(0.5, 0.6);
      video
        ..showFor(3, [_person(0.5, 0.6)], [_player])
        ..showFor(4, [], []);
      final people = [_person(0.5, 0.6), _person(1.2, 0.65)];
      video.showFor(30, people, [_opponent, _player]);

      expect(video.show(people, [_opponent, _player]), 1);
    });

    test('accepts a worse likeness after a while, but no opponent', () {
      final video = known();
      final now = _look(165, 120);
      video.showFor(30, [_person(0.9, 0.6)], [now]);
      expect(video.follower.state, FollowState.lost);

      video.showFor(40, [_person(0.9, 0.6)], [now]);
      expect(video.show([_person(0.9, 0.6)], [now]), 0);

      video.showFor(150, [_person(0.9, 0.6)], [_opponent]);
      expect(video.show([_person(0.9, 0.6)], [_opponent]), isNull);
    });

    test('a partner in the same shirt does not take over', () {
      final video = knownWithPartner();
      for (var i = 0; i < 60; i++) {
        expect(video.show([_person(0.55, 0.6)], [_partner]), isNull);
      }
    });

    test('picks the player, not the partner, after both were hidden', () {
      final video = knownWithPartner()..showFor(20, [], []);
      // They changed sides in the meantime.
      final people = [_person(0.5, 0.6), _person(0.9, 0.6)];
      video.showFor(20, people, [_partner, _player]);

      expect(video.show(people, [_partner, _player]), 1);
    });

    test('lets go when someone in view looks more like the player', () {
      final video = known();
      final people = [_person(0.5, 0.6), _person(0.9, 0.6)];

      video.showFor(40, people, [_partner, _player]);

      expect(video.show(people, [_partner, _player]), 1);
    });

    test('looks wider now and then until the partner is known', () {
      final alone = known();
      var widest = 0.0;
      for (var i = 0; i < 12; i++) {
        alone.show([_person(0.5, 0.6)], [_player]);
        widest = math.max(widest, alone.follower.area!.size);
      }
      final body = alone.follower.area!.size;
      final paired = knownWithPartner();

      expect(widest, greaterThan(body * 1.4));
      for (var i = 0; i < 12; i++) {
        paired.show([_person(0.5, 0.6)], [_player]);
        expect(paired.follower.area!.size, closeTo(body, 0.02));
      }
    });

    test('one frame with odd colours does not lose the player', () {
      final video = known();

      expect(video.show([_person(0.5, 0.6)], [_look(170, 120)]), 0);
      expect(video.show([_person(0.5, 0.6)], [_player]), 0);
    });

    test('does not learn the look while someone is close by', () {
      final video = _Video()..tap(0.5, 0.6);
      final close = [_person(0.5, 0.6), _person(0.62, 0.6)];
      video
        ..showFor(20, close, [_partner, _partner])
        ..showFor(30, [_person(0.5, 0.6)], [_player]);

      expect(video.show([_person(0.5, 0.6)], [_player]), 0);
      expect(video.show([_person(0.5, 0.6)], [_opponent]), isNull);
    });

    test('a new tap forgets the old look', () {
      final video = known()..tap(1.2, 0.6);

      expect(video.show([_person(1.2, 0.6)], [_opponent]), 0);
    });
  });
}

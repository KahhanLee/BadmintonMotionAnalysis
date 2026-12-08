import 'package:flutter_test/flutter_test.dart';
import 'package:shuttlesense/domain/match_score.dart';

void main() {
  group('validateGameScore', () {
    test('accepts normal wins to 21 in either order', () {
      expect(validateGameScore(21, 17), isNull);
      expect(validateGameScore(0, 21), isNull);
      expect(validateGameScore(21, 19), isNull);
    });

    test('accepts deuce wins by 2', () {
      expect(validateGameScore(22, 20), isNull);
      expect(validateGameScore(27, 29), isNull);
    });

    test('accepts 30–28 and the 30–29 golden point', () {
      expect(validateGameScore(30, 28), isNull);
      expect(validateGameScore(29, 30), isNull);
    });

    test('rejects a game nobody has won', () {
      expect(validateGameScore(20, 18), ScoreProblem.noWinner);
      expect(validateGameScore(0, 0), ScoreProblem.noWinner);
    });

    test('rejects a 1-point lead from 20–20', () {
      expect(validateGameScore(21, 20), ScoreProblem.needTwoPointLead);
      expect(validateGameScore(21, 21), ScoreProblem.needTwoPointLead);
      expect(validateGameScore(25, 24), ScoreProblem.needTwoPointLead);
    });

    test('rejects scores past 21 that skip deuce', () {
      expect(validateGameScore(22, 15), ScoreProblem.tooFar);
      expect(validateGameScore(25, 10), ScoreProblem.tooFar);
    });

    test('rejects anything at 30 except 30–28 and 30–29', () {
      expect(validateGameScore(30, 30), ScoreProblem.overCap);
      // 29–27 would already have ended the game.
      expect(validateGameScore(30, 27), ScoreProblem.tooFar);
    });

    test('rejects negative or above 30', () {
      expect(validateGameScore(-1, 21), ScoreProblem.outOfRange);
      expect(validateGameScore(31, 29), ScoreProblem.outOfRange);
    });
  });

  test('MatchScore reports the winner and prints with an en dash', () {
    const score = MatchScore(player: 21, opponent: 17);
    expect(score.playerWon, isTrue);
    expect(score.toString(), '21–17');
  });
}

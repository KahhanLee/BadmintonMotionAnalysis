/// Final score of a single game to 21 (plan §1 "Match format").
class MatchScore {
  const MatchScore({required this.player, required this.opponent});

  final int player;
  final int opponent;

  bool get playerWon => player > opponent;

  @override
  String toString() => '$player–$opponent';
}

/// Why a score isn't a valid finished game.
enum ScoreProblem {
  outOfRange('Scores must be between 0 and 30.'),
  noWinner('Nobody has reached 21 yet.'),
  needTwoPointLead('From 20–20 a player must win by 2 (e.g. 22–20).'),
  tooFar('The game ends at 21 unless it reaches 20–20.'),
  overCap('At 29–29 the next point wins, so 30–29 is the highest score.');

  const ScoreProblem(this.message);

  final String message;
}

/// Checks a finished one-game-to-21 score. Returns null when valid.
///
/// Rules: first to 21 wins; from 20–20 a 2-point lead is needed; at 29–29
/// the next point wins, so 30–29 is the maximum.
ScoreProblem? validateGameScore(int a, int b) {
  if (a < 0 || b < 0 || a > 30 || b > 30) return ScoreProblem.outOfRange;
  final high = a > b ? a : b;
  final low = a > b ? b : a;
  if (high < 21) return ScoreProblem.noWinner;
  if (high == 21) {
    if (low <= 19) return null;
    return ScoreProblem.needTwoPointLead; // 21–20 or 21–21
  }
  // high is 22..30: only reachable through deuce.
  if (high == 30) {
    // 30–28 (from 28–28 with a 2-point lead) or 30–29 (the golden point).
    if (low == 28 || low == 29) return null;
    // 30–30 is past the cap; 30–27 and below would have ended earlier.
    return low == 30 ? ScoreProblem.overCap : ScoreProblem.tooFar;
  }
  if (high - low == 2) return null;
  return low < high - 2 ? ScoreProblem.tooFar : ScoreProblem.needTwoPointLead;
}

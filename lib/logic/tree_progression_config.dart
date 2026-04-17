/// Central configuration for all tree progression rules.
///
/// A "visit" is defined as any day with at least one accomplished victory.
/// See TreeProgressionService for how these rules are applied.
class TreeProgressionConfig {
  TreeProgressionConfig._();

  /// Minimum number of accomplished victories required for a day to
  /// count as a "visit" (awards streak, flowers, and leaves).
  static const int minVictoriesForVisit = 1;

  /// Consecutive streak that unlocks the blue (special 7-day) flower.
  static const int special7DayStreak = 7;

  /// Consecutive streak that unlocks the yellow (special 30-day) flower.
  static const int special30DayStreak = 30;

  /// Every N days of uninterrupted streak, the user earns an additional
  /// regular flower token (on top of the daily one).
  static const int bonusFlowerEveryDays = 5;

  /// Leaves credited to the pool per accomplished-victory count on a visited day,
  /// scaled by the tree's age (young trees earn slowly).
  static int leavesFromVictories(int treeAge, int accomplishedVictories) {
    if (accomplishedVictories <= 0) return 0;
    if (treeAge < 7) {
      return accomplishedVictories ~/ 3;
    } else if (treeAge < 15) {
      return accomplishedVictories ~/ 2;
    }
    return accomplishedVictories;
  }

  /// How many leaves to start decaying on a missed day.
  /// Rule: ~10% of currently alive leaves, clamped to [1, 10].
  /// Returns 0 when there are no alive leaves to decay.
  static int decayCountForMissedDay(int aliveLeafCount) {
    if (aliveLeafCount <= 0) return 0;
    final tenPercent = (aliveLeafCount * 0.10).ceil();
    return tenPercent.clamp(1, 10);
  }
}

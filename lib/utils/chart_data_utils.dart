import '../models/day_entry.dart';
import '../models/emotion.dart';
import '../models/victory_card.dart';

/// Aggregated statistics for a given history period. Computed once and reused
/// by the various summary widgets on the statistics screen.
class StatsSummary {
  final int daysInPeriod;
  final int activeDays;
  final int totalVictories;
  final int bestDayCount;
  final DateTime? bestDay;
  final double? averageMoodValue;
  final Emotion? averageMoodEmotion;
  final Map<Emotion, int> moodCounts;
  final List<TopVictory> topVictories;
  final List<double> weekdayAverages;
  final int bestWeekday;

  const StatsSummary({
    required this.daysInPeriod,
    required this.activeDays,
    required this.totalVictories,
    required this.bestDayCount,
    required this.bestDay,
    required this.averageMoodValue,
    required this.averageMoodEmotion,
    required this.moodCounts,
    required this.topVictories,
    required this.weekdayAverages,
    required this.bestWeekday,
  });

  double get averagePerActiveDay =>
      activeDays == 0 ? 0 : totalVictories / activeDays;

  double get completionRate =>
      daysInPeriod == 0 ? 0 : activeDays / daysInPeriod;
}

class TopVictory {
  final VictoryCard card;
  final int count;

  const TopVictory({required this.card, required this.count});
}

/// Utility class for processing history data into chart-friendly formats
class ChartDataUtils {
  /// Get victory count data for the specified number of days
  /// Returns a map of date (as string YYYY-MM-DD) to victory count
  static Map<String, int> getVictoryDataForPeriod(
    List<DayEntry> history,
    int days,
  ) {
    final now = DateTime.now();
    final data = <String, int>{};

    // Initialize all days with 0 victories
    for (int i = 0; i < days; i++) {
      final date = now.subtract(Duration(days: days - 1 - i));
      final dateKey = formatDateKey(date);
      data[dateKey] = 0;
    }

    // Fill in actual data from history
    for (final entry in history) {
      final dateKey = formatDateKey(entry.date);
      if (data.containsKey(dateKey)) {
        data[dateKey] = entry.victoryCards.length;
      }
    }

    return data;
  }

  /// Get emotion data for the specified number of days
  /// Returns a map of date (as string YYYY-MM-DD) to emotion value (0-4 scale)
  /// Missing days will have null values
  static Map<String, double?> getEmotionDataForPeriod(
    List<DayEntry> history,
    int days,
  ) {
    final now = DateTime.now();
    final data = <String, double?>{};

    // Initialize all days with null
    for (int i = 0; i < days; i++) {
      final date = now.subtract(Duration(days: days - 1 - i));
      final dateKey = formatDateKey(date);
      data[dateKey] = null;
    }

    // Fill in actual data from history
    for (final entry in history) {
      final dateKey = formatDateKey(entry.date);
      if (data.containsKey(dateKey)) {
        data[dateKey] = emotionToValue(entry.emotion);
      }
    }

    return data;
  }

  /// Convert an emotion to a numeric value (0-4 scale)
  /// Null emotion returns null
  static double? emotionToValue(Emotion? emotion) {
    if (emotion == null) return null;
    
    // Find the index of this emotion in the emotions list
    final index = Emotion.emotions.indexOf(emotion);
    if (index < 0) return null;
    
    // Map to 0-4 scale (higher is better mood)
    // Assuming emotions are ordered from worst to best
    return index.toDouble();
  }

  /// Convert a numeric value back to the closest emotion
  static Emotion? valueToEmotion(double? value) {
    if (value == null) return null;
    
    final index = value.round();
    if (index < 0 || index >= Emotion.emotions.length) return null;
    
    return Emotion.emotions[index];
  }

  /// Format a DateTime as YYYY-MM-DD for consistent key usage
  static String formatDateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// Get a short label for a date relative to today
  /// Returns abbreviated day name (M, T, W, etc.) for weekly view
  /// Returns day number for monthly view
  static String getDateLabel(DateTime date, bool isWeekly) {
    if (isWeekly) {
      // Return first letter of weekday
      const weekdays = ['L', 'M', 'M', 'J', 'V', 'S', 'D']; // French abbreviations
      return weekdays[date.weekday - 1];
    } else {
      // Return day number
      return date.day.toString();
    }
  }

  /// Get the maximum victory count from the data for chart scaling
  static int getMaxVictoryCount(Map<String, int> data) {
    if (data.isEmpty) return 9; // Default max for empty data
    final max = data.values.reduce((a, b) => a > b ? a : b);
    return max > 0 ? max : 9; // At least 9 to show full scale
  }

  /// Get a list of dates for the period
  static List<DateTime> getDatesForPeriod(int days) {
    final now = DateTime.now();
    final dates = <DateTime>[];
    
    for (int i = 0; i < days; i++) {
      final date = now.subtract(Duration(days: days - 1 - i));
      dates.add(date);
    }
    
    return dates;
  }

  /// Build a full aggregated summary for the given history and period.
  ///
  /// Only days inside the period (today and the previous [days] - 1 days) are
  /// considered. An "active" day is one with at least one victory OR an
  /// emotion recorded. Victories are counted from accomplished cards only.
  static StatsSummary buildSummary(List<DayEntry> history, int days) {
    final datesInPeriod = getDatesForPeriod(days);
    final keysInPeriod = datesInPeriod.map(formatDateKey).toSet();

    final entriesInPeriod = history
        .where((e) => keysInPeriod.contains(formatDateKey(e.date)))
        .toList();

    int totalVictories = 0;
    int bestDayCount = 0;
    DateTime? bestDay;
    int activeDays = 0;

    double moodSum = 0;
    int moodSamples = 0;

    final moodCounts = <Emotion, int>{};
    final victoryCounts = <int, _VictoryCounter>{};
    final weekdaySumVictories = List<int>.filled(7, 0);
    final weekdayDayCount = List<int>.filled(7, 0);

    for (final date in datesInPeriod) {
      final weekdayIndex = date.weekday - 1; // 0 = Monday
      weekdayDayCount[weekdayIndex] += 1;
    }

    for (final entry in entriesInPeriod) {
      final accomplished =
          entry.victoryCards.where((v) => v.isAccomplished).toList();
      final dayVictoryCount = accomplished.length;
      final hasActivity = dayVictoryCount > 0 || entry.emotion != null;
      if (hasActivity) activeDays += 1;

      totalVictories += dayVictoryCount;
      if (dayVictoryCount > bestDayCount) {
        bestDayCount = dayVictoryCount;
        bestDay = entry.date;
      }

      final weekdayIndex = entry.date.weekday - 1;
      weekdaySumVictories[weekdayIndex] += dayVictoryCount;

      if (entry.emotion != null) {
        moodCounts[entry.emotion!] = (moodCounts[entry.emotion!] ?? 0) + 1;
        final v = emotionToValue(entry.emotion);
        if (v != null) {
          moodSum += v;
          moodSamples += 1;
        }
      }

      for (final card in accomplished) {
        final counter = victoryCounts.putIfAbsent(
          card.id,
          () => _VictoryCounter(card: card, count: 0),
        );
        counter.count += 1;
      }
    }

    final weekdayAverages = List<double>.generate(7, (i) {
      final dayCount = weekdayDayCount[i];
      if (dayCount == 0) return 0;
      return weekdaySumVictories[i] / dayCount;
    });

    int bestWeekday = 0;
    double bestWeekdayValue = -1;
    for (int i = 0; i < 7; i++) {
      if (weekdayAverages[i] > bestWeekdayValue) {
        bestWeekdayValue = weekdayAverages[i];
        bestWeekday = i;
      }
    }

    final avgMood = moodSamples == 0 ? null : moodSum / moodSamples;
    final avgEmotion = avgMood == null ? null : valueToEmotion(avgMood);

    final topVictories = victoryCounts.values
        .map((c) => TopVictory(card: c.card, count: c.count))
        .toList()
      ..sort((a, b) => b.count.compareTo(a.count));

    if (bestDay != null) {
      bestDay = DateTime(bestDay.year, bestDay.month, bestDay.day);
    }

    return StatsSummary(
      daysInPeriod: days,
      activeDays: activeDays,
      totalVictories: totalVictories,
      bestDayCount: bestDayCount,
      bestDay: bestDay,
      averageMoodValue: avgMood,
      averageMoodEmotion: avgEmotion,
      moodCounts: moodCounts,
      topVictories: topVictories,
      weekdayAverages: weekdayAverages,
      bestWeekday: bestWeekday,
    );
  }
}

class _VictoryCounter {
  final VictoryCard card;
  int count;
  _VictoryCounter({required this.card, required this.count});
}

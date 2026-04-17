import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:silva/logic/tree_progression_config.dart';
import 'package:silva/models/day_entry.dart';
import 'package:silva/models/tree_resources.dart';
import 'package:silva/services/database_service.dart';
import 'package:silva/services/preferences_service.dart';
import 'package:silva/services/tree_service.dart';

/// Result of a catch-up pass, useful for UI feedback / tests.
class CatchUpResult {
  final int daysProcessed;
  final int visitedDays;
  final int missedDays;
  final int leavesAwarded;
  final int flowersAwarded;
  final int bonusFlowersAwarded;
  final int backfilledHistoryDays;
  final TreeResources resourcesAfter;

  const CatchUpResult({
    required this.daysProcessed,
    required this.visitedDays,
    required this.missedDays,
    required this.leavesAwarded,
    required this.flowersAwarded,
    required this.bonusFlowersAwarded,
    required this.backfilledHistoryDays,
    required this.resourcesAfter,
  });

  factory CatchUpResult.noop(TreeResources resources) => CatchUpResult(
        daysProcessed: 0,
        visitedDays: 0,
        missedDays: 0,
        leavesAwarded: 0,
        flowersAwarded: 0,
        bonusFlowersAwarded: 0,
        backfilledHistoryDays: 0,
        resourcesAfter: resources,
      );
}

/// Single source of truth for how the tree, streak, leaves, and flowers
/// evolve over calendar time.
///
/// Lifecycle:
///   * [catchUp] is called on app init and on [AppLifecycleState.resumed].
///     It simulates every fully-past calendar day between the last processed
///     day and yesterday (inclusive), awarding/decaying based on the stored
///     [DayEntry] for that day. Today is NOT processed here.
///   * [applyTodayProgress] is called whenever today's [DayEntry] changes
///     (victory toggled, emotion recorded, etc). It awards today's leaves /
///     streak / flower in an idempotent way.
///
/// "Visited" day = DayEntry with >= minVictoriesForVisit accomplished victories.
class TreeProgressionService {
  final TreeController treeController;
  final DatabaseService _db = DatabaseService();

  TreeProgressionService({required this.treeController});

  /// One-shot hydrate on login: if the device has no local TreeResources yet
  /// (fresh install / new device) but the signed-in user has a cloud copy,
  /// restore their streak / leaves / flowers before any catch-up work runs.
  static Future<void> hydrateFromCloudIfNeeded() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final hasLocal = await PreferencesService.hasStoredTreeResources();
    if (hasLocal) return;
    try {
      final cloud = await DatabaseService().getTreeResources(user.uid);
      if (cloud != null) {
        await PreferencesService.saveTreeResources(cloud);
        debugPrint('🌳 Restored TreeResources from cloud for ${user.uid}');
      }
    } catch (e) {
      debugPrint('⚠️ Failed to hydrate TreeResources from cloud: $e');
    }
  }

  /// Saves resources locally and, best-effort, mirrors them to Firestore so
  /// they survive reinstalls and new devices. Cloud failures are swallowed —
  /// local storage remains the source of truth during normal operation.
  Future<void> _persistResources(TreeResources resources) async {
    await PreferencesService.saveTreeResources(resources);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    unawaited(_db.saveTreeResources(user.uid, resources));
  }

  /// Processes every fully-past day since the last run and fills history gaps.
  Future<CatchUpResult> catchUp() async {
    if (treeController.tree == null) {
      final res = await PreferencesService.getTreeResources();
      return CatchUpResult.noop(res);
    }

    final now = DateTime.now();
    final today = _dayOnly(now);
    final yesterday = today.subtract(const Duration(days: 1));

    final lastProcessedRaw = await PreferencesService.getLastTreeUpdateDate();
    var resources = await PreferencesService.getTreeResources();

    // First run ever: anchor to yesterday so we don't simulate an imagined past.
    if (lastProcessedRaw == null) {
      await PreferencesService.setLastTreeUpdateDate(yesterday);
      await applyTodayProgress();
      return CatchUpResult.noop(await PreferencesService.getTreeResources());
    }

    final lastProcessed = _dayOnly(lastProcessedRaw);
    final startDate = lastProcessed.add(const Duration(days: 1));

    if (startDate.isAfter(yesterday)) {
      // Nothing to catch up — already up to date.
      await applyTodayProgress();
      return CatchUpResult.noop(await PreferencesService.getTreeResources());
    }

    final history = await PreferencesService.getHistory();
    final historyCopy = List<DayEntry>.from(history);

    // If a day in our range was "today" last session and got live-applied,
    // its awards are already baked into resources. We still grow the tree
    // for that day, but we must NOT re-award streak/leaves/flowers for it.
    final liveAwardsDate = resources.liveAwardsDate;

    var visited = 0;
    var missed = 0;
    var leavesAwarded = 0;
    var flowersAwarded = 0;
    var bonusFlowersAwarded = 0;
    var backfilled = 0;

    DateTime cursor = startDate;
    while (!cursor.isAfter(yesterday)) {
      final entry = _findEntryForDate(historyCopy, cursor);
      final accomplished = entry?.accomplishedCount ?? 0;
      final isVisited = accomplished >= TreeProgressionConfig.minVictoriesForVisit;
      final alreadyLiveApplied =
          liveAwardsDate != null && _isSameDay(liveAwardsDate, cursor);

      // Tree grows every day regardless.
      treeController.advanceOneDay(notify: false);
      final treeAge = treeController.tree!.age;

      if (isVisited && alreadyLiveApplied) {
        // Already counted via applyTodayProgress() when this day was "today".
        // Just tally for reporting.
        visited++;
      } else if (isVisited) {
        final earned =
            TreeProgressionConfig.leavesFromVictories(treeAge, accomplished);

        final newStreak = resources.streak + 1;
        var flowersThisDay = 1; // daily flower
        if (newStreak > 0 &&
            newStreak % TreeProgressionConfig.bonusFlowerEveryDays == 0) {
          flowersThisDay += 1;
          bonusFlowersAwarded += 1;
        }

        resources = resources.copyWith(
          streak: newStreak,
          leafCount: resources.leafCount + earned,
          flowerCount: resources.flowerCount + flowersThisDay,
          lastStreakUpdate: cursor,
        );

        visited++;
        leavesAwarded += earned;
        flowersAwarded += flowersThisDay;
      } else {
        // Missed day: decay some alive leaves and reset streak + milestones.
        final alive = treeController.tree!
            .getAllLeaves()
            .where((l) =>
                l.healthState.index == 0 /* LeafHealthState.alive */)
            .length;
        final decayN = TreeProgressionConfig.decayCountForMissedDay(alive);
        if (decayN > 0) {
          treeController.startDecay(decayN, notify: false);
        }

        resources = resources.copyWith(
          streak: 0,
          lastStreakUpdate: cursor,
          lastClaimed7DayMilestone: 0,
          lastClaimed30DayMilestone: 0,
        );

        // Backfill a blank history entry so History view has no gaps.
        if (entry == null) {
          historyCopy.add(DayEntry(
            date: cursor,
            emotion: null,
            comment: null,
            victoryCards: const [],
          ));
          backfilled++;
        }
        missed++;
      }

      cursor = cursor.add(const Duration(days: 1));
    }

    // Starting a brand-new "today": clear live-award tracking so
    // applyTodayProgress() can start fresh for the current day.
    resources = resources.copyWith(
      liveAwardsDate: today,
      liveLeavesAwarded: 0,
      liveStreakApplied: false,
      liveBonusFlowerGranted: false,
    );

    // Persist results of the catch-up pass.
    await PreferencesService.saveTreeState(treeController.tree!);
    await _persistResources(resources);
    await PreferencesService.setLastTreeUpdateDate(yesterday);
    if (backfilled > 0) {
      historyCopy.sort((a, b) => b.date.compareTo(a.date));
      await PreferencesService.saveHistoryList(historyCopy);
    }

    // Nudge UI observers once now that the tree may have changed shape.
    treeController.setTree(treeController.tree!);

    // Finally apply today's awards based on current victory state.
    await applyTodayProgress();

    final finalResources = await PreferencesService.getTreeResources();
    final result = CatchUpResult(
      daysProcessed: visited + missed,
      visitedDays: visited,
      missedDays: missed,
      leavesAwarded: leavesAwarded,
      flowersAwarded: flowersAwarded,
      bonusFlowersAwarded: bonusFlowersAwarded,
      backfilledHistoryDays: backfilled,
      resourcesAfter: finalResources,
    );

    debugPrint(
        '🌳 catchUp: ${result.daysProcessed} days (${result.visitedDays} visited, ${result.missedDays} missed), '
        '+${result.leavesAwarded} leaves, +${result.flowersAwarded} flowers, '
        'backfilled ${result.backfilledHistoryDays} history entries');
    return result;
  }

  /// Idempotently applies today's streak/leaves/flower awards based on
  /// today's DayEntry. Safe to call multiple times per day (e.g. after
  /// every victory toggle) — it uses the live-* fields on TreeResources
  /// to avoid double-counting.
  Future<void> applyTodayProgress() async {
    if (treeController.tree == null) return;
    final today = _dayOnly(DateTime.now());

    var resources = await PreferencesService.getTreeResources();

    // If the live-* fields reference a previous day (or no day), reset them.
    final liveDate = resources.liveAwardsDate;
    final liveMatchesToday = liveDate != null && _isSameDay(liveDate, today);
    if (!liveMatchesToday) {
      resources = resources.copyWith(
        liveAwardsDate: today,
        liveLeavesAwarded: 0,
        liveStreakApplied: false,
        liveBonusFlowerGranted: false,
      );
    }

    final history = await PreferencesService.getHistory();
    final todayEntry = _findEntryForDate(history, today);
    final accomplished = todayEntry?.accomplishedCount ?? 0;
    final isVisited = accomplished >= TreeProgressionConfig.minVictoriesForVisit;

    if (!isVisited) {
      // No live awards yet. Persist only if we cleared stale live fields.
      if (!liveMatchesToday) {
        await _persistResources(resources);
      }
      return;
    }

    final treeAge = treeController.tree!.age;
    final desiredLeaves =
        TreeProgressionConfig.leavesFromVictories(treeAge, accomplished);
    final leafDelta = desiredLeaves - resources.liveLeavesAwarded;

    var streakToAdd = 0;
    var flowerDelta = 0;
    if (!resources.liveStreakApplied) {
      streakToAdd = 1;
      flowerDelta += 1; // daily flower
    }

    final newStreak = resources.streak + streakToAdd;

    var bonusGranted = resources.liveBonusFlowerGranted;
    if (!bonusGranted &&
        newStreak > 0 &&
        newStreak % TreeProgressionConfig.bonusFlowerEveryDays == 0) {
      flowerDelta += 1;
      bonusGranted = true;
    }

    final nothingToApply =
        leafDelta == 0 && streakToAdd == 0 && flowerDelta == 0;
    if (nothingToApply && liveMatchesToday) return;

    resources = resources.copyWith(
      leafCount: resources.leafCount + leafDelta,
      flowerCount: resources.flowerCount + flowerDelta,
      streak: newStreak,
      lastStreakUpdate: today,
      liveLeavesAwarded: desiredLeaves,
      liveStreakApplied: true,
      liveBonusFlowerGranted: bonusGranted,
    );

    await _persistResources(resources);
  }

  // -------- helpers --------

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);
  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static DayEntry? _findEntryForDate(List<DayEntry> history, DateTime d) {
    for (final e in history) {
      if (_isSameDay(e.date, d)) return e;
    }
    return null;
  }
}

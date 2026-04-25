import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/theme_config.dart';
import '../models/app_category.dart';
import '../models/day_entry.dart';
import '../models/emotion.dart';
import '../models/victory_card.dart';
import '../models/victory_repository.dart';
import '../models/tree/tree_state.dart';
import '../models/tree_resources.dart';

class PreferencesService {
  static const String _themeKey = 'selected_theme';
  static const String _notificationsEnabledKey = 'notifications_enabled';
  static const String _historyKey = 'day_history';
  static const String _lastResetDateKey = 'last_reset_date';
  static const String _userNameKey = 'user_name';
  static const String _dateOfBirthKey = 'date_of_birth';
  static const String _onboardingCompleteKey = 'onboarding_complete';
  static const String _todayVictoriesKey = 'today_victories';
  static const String _treeStateKey = 'tree_state';
  static const String _lastTreeUpdateDateKey = 'last_tree_update_date';
  static const String _localeKey = 'locale';
  static const String _soundEnabledKey = 'sound_enabled';
  static const String _hapticEnabledKey = 'haptic_enabled';
  static const String _soundVolumeKey = 'sound_volume';
  static const String _treeResourcesKey = 'tree_resources';
  static const String _historyMigratedKey = 'history_migrated';
  static const String _quoteLastShownDateKey = 'quote_last_shown_date';
  static const String _yesterdayPromptDismissedForKey =
      'yesterday_prompt_dismissed_for';
  static const String _lastSyncedAtKeyPrefix = 'last_synced_at_';

  static String _getQuoteOrderKey(String languageCode) => 'quote_order_$languageCode';
  static String _getCurrentQuoteIndexKey(String languageCode) => 'current_quote_index_$languageCode';

  // Migration Status
  // Stored per-user so that signing in on a new device (or reinstalling the
  // app with a different Firebase user) still triggers the Firestore → local
  // history migration for that user.
  static String _migrationKeyFor(String? uid) =>
      uid == null ? _historyMigratedKey : '${_historyMigratedKey}_$uid';

  static Future<bool> isHistoryMigrated({String? uid}) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_migrationKeyFor(uid)) ?? false;
  }

  static Future<void> setHistoryMigrated(bool migrated, {String? uid}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_migrationKeyFor(uid), migrated);
  }

  // Thème
  static Future<AppTheme> getTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final themeIndex = prefs.getInt(_themeKey) ?? 0;
    return AppTheme.values[themeIndex];
  }

  static Future<void> setTheme(AppTheme theme) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_themeKey, theme.index);
  }

  // Notifications
  static Future<bool> areNotificationsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_notificationsEnabledKey) ?? true;
  }

  static Future<void> setNotificationsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notificationsEnabledKey, enabled);
  }

  // Historique
  static Future<List<DayEntry>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final historyJson = prefs.getString(_historyKey);
    if (historyJson == null) return [];
    
    try {
      final List<dynamic> jsonList = jsonDecode(historyJson);
      return jsonList
          .map((json) => DayEntry.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      // En cas d'erreur de parsing, retourner une liste vide
      return [];
    }
  }

  static Future<void> saveDayEntry(DayEntry entry) async {
    final history = await getHistory();

    final stamped = entry.copyWith(lastModifiedAt: DateTime.now());

    final existingIndex = history.indexWhere((e) =>
        e.date.year == stamped.date.year &&
        e.date.month == stamped.date.month &&
        e.date.day == stamped.date.day);

    if (existingIndex >= 0) {
      history[existingIndex] = stamped;
    } else {
      history.add(stamped);
    }

    final prefs = await SharedPreferences.getInstance();
    final jsonList = history.map((e) => e.toJson()).toList();
    await prefs.setString(_historyKey, jsonEncode(jsonList));
  }

  /// Bulk-save the entire history list in one operation. Used by the
  /// progression catch-up to backfill missed-day entries efficiently.
  static Future<void> saveHistoryList(List<DayEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = entries.map((e) => e.toJson()).toList();
    await prefs.setString(_historyKey, jsonEncode(jsonList));
  }

  // Initialiser les données mock d'une semaine (seulement si l'historique est vide)
  static Future<void> initializeMockData() async {
    if (!kDebugMode) return;

    final history = await getHistory();
    if (history.isNotEmpty) return; // Ne pas écraser les données existantes

    final now = DateTime.now();
    final defaultVictories = VictoryRepository.defaultVictories;
    final random = Random();
    
    // Liste de commentaires possibles
    final possibleComments = [
      'Très belle journée, je me sens vraiment bien !',
      'Journée tranquille, quelques moments de repos.',
      'Journée difficile mais j\'ai tenu bon.',
      'Belle énergie aujourd\'hui !',
      'Petit à petit, jour après jour.',
      'J\'ai fait de mon mieux aujourd\'hui.',
      'Quelques moments difficiles mais j\'ai réussi à tenir.',
      'Journée calme et reposante.',
      'Je suis fière de mes petits pas.',
      'Chaque victoire compte, même les plus petites.',
      'J\'ai pris soin de moi aujourd\'hui.',
      'Journée chargée mais j\'ai géré.',
      null, // Parfois pas de commentaire
      null,
    ];
    
    final mockEntries = <DayEntry>[];
    
    // Générer des données pour les 7 derniers jours
    // Garantir qu'au moins 4 jours sur 7 sont remplis
    final filledDaysCount = random.nextInt(4) + 4; // Entre 4 et 7 jours remplis
    final filledDaysIndices = <int>{};
    
    // Choisir aléatoirement quels jours seront remplis
    while (filledDaysIndices.length < filledDaysCount) {
      filledDaysIndices.add(random.nextInt(7));
    }
    
    for (int i = 0; i < 7; i++) {
      final date = now.subtract(Duration(days: i + 1));
      final isFilled = filledDaysIndices.contains(i);
      
      if (isFilled) {
        // Choisir une émotion aléatoire
        final emotionIndex = random.nextInt(Emotion.emotions.length);
        final emotion = Emotion.emotions[emotionIndex];
        
        // Choisir un commentaire aléatoire (ou null)
        final commentIndex = random.nextInt(possibleComments.length);
        final comment = possibleComments[commentIndex];
        
        // Choisir un nombre aléatoire de victoires (entre 2 et 7)
        final numVictories = random.nextInt(6) + 2; // 2 à 7 victoires
        final shuffledVictories = List<VictoryCard>.from(defaultVictories);
        shuffledVictories.shuffle(random);
        final selectedVictories = shuffledVictories
            .take(numVictories)
            .map((v) => v.copyWith(isAccomplished: true))
            .toList();
        
        mockEntries.add(DayEntry(
          date: date,
          emotion: emotion,
          comment: comment,
          victoryCards: selectedVictories,
        ));
      } else {
        // Jour vide
        mockEntries.add(DayEntry(
          date: date,
          emotion: null,
          comment: null,
          victoryCards: [],
        ));
      }
    }

    // Sauvegarder les données mock
    final prefs = await SharedPreferences.getInstance();
    final jsonList = mockEntries.map((e) => e.toJson()).toList();
    await prefs.setString(_historyKey, jsonEncode(jsonList));
  }

  // Date de dernière réinitialisation des victoires
  static Future<DateTime?> getLastResetDate() async {
    final prefs = await SharedPreferences.getInstance();
    final dateString = prefs.getString(_lastResetDateKey);
    if (dateString == null) return null;
    return DateTime.parse(dateString);
  }

  static Future<void> setLastResetDate(DateTime date) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastResetDateKey, date.toIso8601String());
  }

  static Future<bool> shouldResetVictories() async {
    final lastReset = await getLastResetDate();
    if (lastReset == null) return true;
    
    final now = DateTime.now();
    // Vérifier si on est passé à un nouveau jour
    return now.year != lastReset.year ||
        now.month != lastReset.month ||
        now.day != lastReset.day;
  }

  // User name
  static Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userNameKey);
  }

  static Future<void> setUserName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userNameKey, name);
  }

  // Date of birth
  static Future<DateTime?> getDateOfBirth() async {
    final prefs = await SharedPreferences.getInstance();
    final dateString = prefs.getString(_dateOfBirthKey);
    if (dateString == null) return null;
    return DateTime.parse(dateString);
  }

  static Future<void> setDateOfBirth(DateTime date) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_dateOfBirthKey, date.toIso8601String());
  }

  // Onboarding completion
  static Future<bool> isOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardingCompleteKey) ?? false;
  }

  static Future<void> setOnboardingComplete(bool complete) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingCompleteKey, complete);
  }

  // App Category
  static Future<AppCategory?> getAppCategory() async {
    final prefs = await SharedPreferences.getInstance();
    final categoryIndex = prefs.getInt('app_category');
    if (categoryIndex == null) return null;
    if (categoryIndex >= 0 && categoryIndex < AppCategory.values.length) {
      return AppCategory.values[categoryIndex];
    }
    return null;
  }

  static Future<void> setAppCategory(AppCategory category) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('app_category', category.index);
  }

  // Victoires du jour
  static Future<List<VictoryCard>> getTodayVictories() async {
    final prefs = await SharedPreferences.getInstance();
    final victoriesJson = prefs.getString(_todayVictoriesKey);
    
    if (victoriesJson == null) {
      // Si aucune victoire sauvegardée, retourner les victoires de la catégorie sélectionnée
      final category = await getAppCategory();
      if (category != null) {
        return VictoryRepository.getVictoriesForCategory(category);
      }
      return VictoryRepository.defaultVictories;
    }
    
    try {
      final List<dynamic> jsonList = jsonDecode(victoriesJson);
      return jsonList.map((json) {
        final map = json as Map<String, dynamic>;
        return VictoryCard.fromJson(map);
      }).toList();
    } catch (e) {
      final category = await getAppCategory();
      if (category != null) {
        return VictoryRepository.getVictoriesForCategory(category);
      }
      return VictoryRepository.defaultVictories;
    }
  }

  static Future<void> saveTodayVictories(List<VictoryCard> victories) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = victories.map((v) => v.toJson()).toList();
    await prefs.setString(_todayVictoriesKey, jsonEncode(jsonList));
  }

  /// Clears any cached today-victories so the next read falls back to the
  /// defaults for the user's current category. Used when the category changes
  /// during onboarding.
  static Future<void> clearTodayVictories() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_todayVictoriesKey);
  }

  static Future<void> markVictoryAsAccomplished(int victoryId) async {
    final victories = await getTodayVictories();
    final index = victories.indexWhere((v) => v.id == victoryId);
    if (index >= 0) {
      // Create a new list with the updated victory (immutable pattern)
      final updatedVictories = List<VictoryCard>.from(victories);
      updatedVictories[index] = victories[index].copyWith(
        isAccomplished: true,
        timestamp: DateTime.now(),
      );
      await saveTodayVictories(updatedVictories);
    }
  }

  // Arbre
  static Future<TreeState?> getTreeState() async {
    final prefs = await SharedPreferences.getInstance();
    final treeJson = prefs.getString(_treeStateKey);
    if (treeJson == null) return null;

    try {
      final Map<String, dynamic> json = jsonDecode(treeJson);
      return TreeState.fromJson(json);
    } catch (e) {
      return null;
    }
  }

  static Future<void> saveTreeState(TreeState tree) async {
    final prefs = await SharedPreferences.getInstance();
    final json = tree.toJson();
    await prefs.setString(_treeStateKey, jsonEncode(json));
  }

  static Future<DateTime?> getLastTreeUpdateDate() async {
    final prefs = await SharedPreferences.getInstance();
    final dateString = prefs.getString(_lastTreeUpdateDateKey);
    if (dateString == null) return null;
    return DateTime.parse(dateString);
  }

  static Future<void> setLastTreeUpdateDate(DateTime date) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastTreeUpdateDateKey, date.toIso8601String());
  }

  // Locale preference
  static Future<String?> getLocale() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_localeKey);
  }

  static Future<void> setLocale(String? localeCode) async {
    final prefs = await SharedPreferences.getInstance();
    if (localeCode == null) {
      await prefs.remove(_localeKey);
    } else {
      await prefs.setString(_localeKey, localeCode);
    }
  }

  // Sound settings
  static Future<bool> getSoundEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_soundEnabledKey) ?? true;
  }

  static Future<void> setSoundEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_soundEnabledKey, enabled);
  }

  static Future<double> getSoundVolume() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_soundVolumeKey) ?? 0.7;
  }

  static Future<void> setSoundVolume(double volume) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_soundVolumeKey, volume);
  }

  // Haptic settings
  static Future<bool> getHapticEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_hapticEnabledKey) ?? true;
  }

  static Future<void> setHapticEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_hapticEnabledKey, enabled);
  }

  // Tree Resources
  /// Whether any tree-resources payload has ever been persisted on this
  /// device. Distinguishes "fresh install" from "user has legitimately zero
  /// leaves/flowers" — used to decide whether to hydrate from the cloud.
  static Future<bool> hasStoredTreeResources() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_treeResourcesKey);
  }

  static Future<TreeResources> getTreeResources() async {
    final prefs = await SharedPreferences.getInstance();
    final resourcesJson = prefs.getString(_treeResourcesKey);
    
    if (resourcesJson == null) {
      return TreeResources.initial();
    }
    
    try {
      final Map<String, dynamic> json = jsonDecode(resourcesJson);
      var resources = TreeResources.fromJson(json);
      
      // Check if daily reset is needed
      // No longer needed for flowers as they are earned by streaks
      // But we might want to reset other things if needed.
      // For now, just return resources.
      
      return resources;
    } catch (e) {
      return TreeResources.initial();
    }
  }

  static Future<void> saveTreeResources(TreeResources resources) async {
    final prefs = await SharedPreferences.getInstance();
    final json = resources.toJson();
    await prefs.setString(_treeResourcesKey, jsonEncode(json));
  }

  // Daily Quotes
  static Future<List<int>?> getQuoteOrder(String languageCode) async {
    final prefs = await SharedPreferences.getInstance();
    final orderString = prefs.getString(_getQuoteOrderKey(languageCode));
    if (orderString == null) return null;
    try {
      final List<dynamic> jsonList = jsonDecode(orderString);
      return jsonList.cast<int>();
    } catch (e) {
      return null;
    }
  }

  static Future<void> saveQuoteOrder(String languageCode, List<int> order) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_getQuoteOrderKey(languageCode), jsonEncode(order));
  }

  static Future<int> getCurrentQuoteIndex(String languageCode) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_getCurrentQuoteIndexKey(languageCode)) ?? 0;
  }

  static Future<void> saveCurrentQuoteIndex(String languageCode, int index) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_getCurrentQuoteIndexKey(languageCode), index);
  }

  static Future<DateTime?> getQuoteLastShownDate() async {
    final prefs = await SharedPreferences.getInstance();
    final dateString = prefs.getString(_quoteLastShownDateKey);
    if (dateString == null) return null;
    return DateTime.parse(dateString);
  }

  static Future<void> saveQuoteLastShownDate(DateTime date) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_quoteLastShownDateKey, date.toIso8601String());
  }

  /// Day-key (`yyyy-mm-dd`) for which the "complete yesterday's emotion"
  /// prompt has already been shown to (and dismissed or completed by) the
  /// user. Persisted so a process kill does not re-open the prompt on every
  /// cold start.
  static Future<String?> getYesterdayPromptDismissedFor() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_yesterdayPromptDismissedForKey);
  }

  static Future<void> setYesterdayPromptDismissedFor(String dayKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_yesterdayPromptDismissedForKey, dayKey);
  }

  /// Per-user marker of the last time we successfully pushed dirty
  /// `DayEntry` rows to Firestore. Used by `DatabaseService.syncDirtyEntries`
  /// to decide which local entries are newer than the cloud copy.
  static Future<DateTime?> getLastSyncedAt(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final iso = prefs.getString('$_lastSyncedAtKeyPrefix$uid');
    if (iso == null) return null;
    return DateTime.tryParse(iso);
  }

  static Future<void> setLastSyncedAt(String uid, DateTime when) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_lastSyncedAtKeyPrefix$uid',
      when.toIso8601String(),
    );
  }

  static const String _morningReminderMinKey = 'morning_reminder_minutes_from_midnight';
  static const String _eveningReminderMinKey = 'evening_reminder_minutes_from_midnight';

  /// Minutes since midnight for the morning quote notification (default 9:00).
  static Future<int> getMorningReminderMinutesFromMidnight() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_morningReminderMinKey) ?? (9 * 60);
  }

  static Future<void> setMorningReminderMinutesFromMidnight(int value) async {
    final prefs = await SharedPreferences.getInstance();
    final clamped = value.clamp(0, 24 * 60 - 1);
    await prefs.setInt(_morningReminderMinKey, clamped);
  }

  /// Minutes since midnight for the evening "finish day" reminder (default 22:00).
  static Future<int> getEveningReminderMinutesFromMidnight() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_eveningReminderMinKey) ?? (22 * 60);
  }

  static Future<void> setEveningReminderMinutesFromMidnight(int value) async {
    final prefs = await SharedPreferences.getInstance();
    final clamped = value.clamp(0, 24 * 60 - 1);
    await prefs.setInt(_eveningReminderMinKey, clamped);
  }

  /// `null` if the user has never answered the consent prompt; otherwise granted/denied.
  static Future<bool?> getAnalyticsConsent() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey('analytics_consent')) return null;
    return prefs.getBool('analytics_consent');
  }

  static Future<void> setAnalyticsConsent(bool granted) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('analytics_consent', granted);
  }

  static Future<String> exportHistoryAsJsonString() async {
    final history = await getHistory();
    return jsonEncode(history.map((e) => e.toJson()).toList());
  }

  /// Wipes every preference key this app owns.
  ///
  /// Used by the account-deletion flow so the next signed-in user starts
  /// from a truly clean slate (no cached history, theme, locale, tree
  /// resources, etc.). Only this app's `SharedPreferences` instance is
  /// affected — system-level state (notification permissions, OS theme)
  /// is untouched.
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}


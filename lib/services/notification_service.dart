import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import 'preferences_service.dart';
import '../app_navigator.dart';
import '../screens/day_completion_screen.dart';
import '../models/emotion.dart';
import '../utils/quotes_data.dart';
import '../l10n/app_localizations.dart';
import '../l10n/app_localizations_en.dart';
import '../l10n/app_localizations_es.dart';
import '../l10n/app_localizations_fr.dart';
import '../utils/localization_utils.dart';
import 'analytics_service.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  static const platform = MethodChannel('com.silva/notifications');

  /// Fires ~3 days after last background; cancelled when user returns.
  static const int _reengagementNotificationId = 776;
  
  // Callback pour gérer la navigation depuis la notification
  static VoidCallback? onNotificationTappedCallback;
  
  // Constantes pour identifier le type de notification
  static const String _morningNotificationType = 'morning_quote';
  static const String _eveningNotificationType = 'evening_reminder';
  static const String _dayReminderNotificationType = 'day_reminder';
  
  // Constantes pour les actions de notification
  static const String _actionCompleteNow = 'action_complete_now';
  static const String _actionMarkDone = 'action_mark_done';

  // Get current locale code from preferences
  static Future<String> _getLocaleCode() async {
    final localeCode = await PreferencesService.getLocale();
    return localeCode ?? 'fr'; // Default to French
  }

  /// Fallback when [PreferencesService.getUserName] is null — fits each locale’s greeting style.
  static String _defaultNameForLocale(String localeCode) {
    switch (localeCode) {
      case 'en':
        return 'you';
      case 'es':
        return 'Amiga';
      default:
        return 'vous';
    }
  }

  // Create appropriate AppLocalizations instance
  static AppLocalizations _getLocalizations(String localeCode) {
    if (localeCode == 'en') {
      return AppLocalizationsEn();
    }
    if (localeCode == 'es') {
      return AppLocalizationsEs();
    }
    return AppLocalizationsFr();
  }

  // Get current quote in the appropriate language
  static Future<String> _getCurrentQuote({DateTime? targetDate}) async {
    final localeCode = await _getLocaleCode();
    final quotes = getDailyQuotes(localeCode);
    if (quotes.isEmpty) return "";

    final date = targetDate ?? DateTime.now();

    // Try to use randomized order
    final order = await PreferencesService.getQuoteOrder(localeCode);
    
    if (order != null && order.length == quotes.length) {
      var currentIndex = await PreferencesService.getCurrentQuoteIndex(localeCode);
      final lastShownDate = await PreferencesService.getQuoteLastShownDate();
      
      if (lastShownDate != null) {
        // Calculate difference in days to predict the index
        final d1 = DateTime(lastShownDate.year, lastShownDate.month, lastShownDate.day);
        final d2 = DateTime(date.year, date.month, date.day);
        final diff = d2.difference(d1).inDays;
        
        if (diff > 0) {
          currentIndex = (currentIndex + diff) % quotes.length;
        }
      }
      
      if (currentIndex < order.length) {
        return quotes[order[currentIndex]];
      }
    }

    // Fallback to deterministic logic if preference is missing or invalid
    final dayOfYear = date.difference(
      DateTime(date.year, 1, 1),
    ).inDays;
    return quotes[dayOfYear % quotes.length];
  }

  static Future<void> initialize() async {
    debugPrint('🔔 Initializing notification service...');
    tz.initializeTimeZones();
    try {
      final localTimeZone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(localTimeZone));
      debugPrint('🕒 Local timezone set to $localTimeZone');
    } catch (e) {
      debugPrint('⚠️ Could not detect local timezone, falling back to UTC: $e');
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const macosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
      macOS: macosSettings,
    );

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Create notification channels for Android 8.0+
    // This is REQUIRED for notifications to work on Android
    final androidPlugin = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    
    if (androidPlugin != null) {
      final localeCode = await PreferencesService.getLocale() ?? 'fr';
      final l10n = _getLocalizations(localeCode);

      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          'daily_reminder',
          l10n.notifChannelDailyName,
          description: l10n.notifChannelDailyDescription,
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );

      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          'morning_quote',
          l10n.notifChannelMorningName,
          description: l10n.notifChannelMorningDescription,
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );

      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          'day_reminder',
          l10n.notifChannelDayReminderName,
          description: l10n.notifChannelDayReminderDescription,
          importance: Importance.high,
          playSound: true,
          enableVibration: true,
        ),
      );

      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          'test_channel',
          l10n.notifChannelTestName,
          description: l10n.notifChannelTestDescription,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
      );

      debugPrint('✅ Android notification channels created');
    }

    debugPrint('✅ Notification service initialized');
    
    // Les catégories d'actions iOS sont configurées nativement dans AppDelegate.swift
    // Pas besoin d'appel de méthode channel ici
  }

  static void _onNotificationTapped(NotificationResponse response) async {
    final navigator = navigatorKey.currentState;
    
    // Identifier le type de notification via le payload ou l'ID
    final notificationType = response.payload ?? '';
    final notificationId = response.id ?? -1;
    final actionId = response.actionId;

    // Track notification opened
    await AnalyticsService.instance.logEvent(
      name: AnalyticsEvents.notificationOpened,
      parameters: {
        AnalyticsParams.campaign: notificationType.isNotEmpty ? notificationType : 'unknown',
      },
    );

    if (notificationId == _reengagementNotificationId) {
      if (navigator != null) {
        navigator.popUntil((route) => route.isFirst);
      }
      return;
    }

    // Gérer les actions des notifications de rappel de la journée
    final isDayReminder = notificationId == 2 || 
                         notificationId == 3 || 
                         notificationId == 996 || 
                         notificationId == 997 || 
                         notificationType.startsWith(_dayReminderNotificationType);
    
    if (isDayReminder) {
      if (actionId == _actionMarkDone) {
        // Action "J'ai fait cette action" -> marquer la victoire comme accomplie
        final payload = response.payload ?? '';
        // Le payload contient "day_reminder|victoryId"
        final parts = payload.split('|');
        if (parts.length >= 2) {
          final victoryId = int.tryParse(parts[1]);
          if (victoryId != null) {
            await PreferencesService.markVictoryAsAccomplished(victoryId);
            // Reprogrammer les rappels pour exclure cette victoire
            await scheduleDayReminders();
            // Annuler la notification
            await _notifications.cancel(notificationId);
            // Si l'app est ouverte, retourner à l'accueil pour rafraîchir l'interface
            if (navigator != null) {
              navigator.popUntil((route) => route.isFirst);
            }
          }
        }
        return;
      } else {
        // Tap sur la notification -> ouvrir l'app
        if (navigator != null) {
          navigator.popUntil((route) => route.isFirst);
        }
        return;
      }
    }
    
    // Gérer les actions des notifications du soir
    if (notificationId == 0 || notificationId == 999 || notificationType == _eveningNotificationType) {
      if (actionId == _actionCompleteNow) {
        // Action "Terminer maintenant" -> ouvrir l'écran de complétion
        if (navigator != null) {
          if (onNotificationTappedCallback != null) {
            onNotificationTappedCallback!();
            return;
          }
          
          final victories = await PreferencesService.getTodayVictories();
          navigator.push(
            MaterialPageRoute(
              builder: (context) => DayCompletionScreen(
                victories: victories,
                onComplete: (Emotion emotion, String comment) {
                  navigator.pop();
                },
              ),
            ),
          );
        }
        return;
      } else {
        // Tap sur la notification elle-même (sans action) -> ouvrir l'écran de complétion
        if (navigator != null) {
          if (onNotificationTappedCallback != null) {
            onNotificationTappedCallback!();
            return;
          }
          
          final victories = await PreferencesService.getTodayVictories();
          navigator.push(
            MaterialPageRoute(
              builder: (context) => DayCompletionScreen(
                victories: victories,
                onComplete: (Emotion emotion, String comment) {
                  navigator.pop();
                },
              ),
            ),
          );
        }
        return;
      }
    }
    
    // Notification du matin (ID 1 ou 998) -> naviguer vers l'accueil
    if (notificationId == 1 || notificationId == 998 || notificationType == _morningNotificationType) {
      // Pop toutes les routes jusqu'à la racine (accueil)
      if (navigator != null) {
        navigator.popUntil((route) => route.isFirst);
      }
      return;
    }
  }
  

  static Future<bool> requestPermissions() async {
    final android = await _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    final ios = await _notifications
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
    return (android ?? false) || (ios ?? false);
  }

  /// Morning quote, evening reminder, and in-day reminders — gated by
  /// [PreferencesService.areNotificationsEnabled]. Safe to call on every
  /// launch once the plugin is initialized (and after OS permission is
  /// granted, if applicable).
  static Future<void> scheduleAllRecurringNotifications() async {
    await scheduleDailyNotification();
    await scheduleMorningNotification();
    await scheduleDayReminders();
  }

  static Future<void> scheduleDailyNotification() async {
    final enabled = await PreferencesService.areNotificationsEnabled();
    if (!enabled) {
      await cancelDailyNotification();
      await cancelMorningNotification();
      await cancelDayReminders();
      return;
    }

    // Get locale and localizations
    final localeCode = await _getLocaleCode();
    final l10n = _getLocalizations(localeCode);
    
    // Get user name
    final userName = await PreferencesService.getUserName();
    final name = userName ?? _defaultNameForLocale(localeCode);
    
    // Format message
    final title = l10n.notifFinishDay;
    final body = l10n.notifFinishDayBody(name);

    final when = await _nextEveningReminderTime();

    await _notifications.zonedSchedule(
      0,
      title,
      body,
      when,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_reminder',
          l10n.notifChannelDailyName,
          channelDescription: l10n.notifChannelDailyDescription,
          importance: Importance.high,
          priority: Priority.high,
          actions: [
            AndroidNotificationAction(
              _actionCompleteNow,
              l10n.notifFinishNow,
              showsUserInterface: true,
            ),
          ],
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          categoryIdentifier: 'EVENING_REMINDER',
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: _eveningNotificationType,
    );

    debugPrint('✅ Scheduled daily notification for $when');
  }

  static Future<tz.TZDateTime> _nextEveningReminderTime() async {
    final mins =
        await PreferencesService.getEveningReminderMinutesFromMidnight();
    final h = mins ~/ 60;
    final min = mins % 60;
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      h,
      min,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    return scheduledDate;
  }

  static Future<void> cancelDailyNotification() async {
    await _notifications.cancel(0);
  }

  static Future<void> scheduleMorningNotification() async {
    final enabled = await PreferencesService.areNotificationsEnabled();
    if (!enabled) {
      await cancelMorningNotification();
      return;
    }

    // Get locale and localizations
    final localeCode = await _getLocaleCode();
    final l10n = _getLocalizations(localeCode);
    
    // Get user name
    final userName = await PreferencesService.getUserName();
    final name = userName ?? _defaultNameForLocale(localeCode);
    
    final scheduledDate = await _nextMorningReminderTime();

    // Get quote of the day for that date
    final quote = await _getCurrentQuote(targetDate: scheduledDate);
    
    // Format message
    final title = l10n.notifGoodMorning(name);
    final body = l10n.notifQuoteOfDay(quote);

    await _notifications.zonedSchedule(
      1, // Different ID from evening notification (0)
      title,
      body,
      scheduledDate,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'morning_quote',
          l10n.notifChannelMorningName,
          channelDescription: l10n.notifChannelMorningDescription,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: _morningNotificationType,
    );
    
    debugPrint('✅ Scheduled morning notification for $scheduledDate');
  }

  static Future<tz.TZDateTime> _nextMorningReminderTime() async {
    final mins =
        await PreferencesService.getMorningReminderMinutesFromMidnight();
    final h = mins ~/ 60;
    final min = mins % 60;
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      h,
      min,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    return scheduledDate;
  }

  static Future<void> cancelMorningNotification() async {
    await _notifications.cancel(1);
  }

  static Future<void> scheduleDayReminders() async {
    final enabled = await PreferencesService.areNotificationsEnabled();
    if (!enabled) {
      await cancelDayReminders();
      return;
    }

    // Get locale and localizations
    final localeCode = await _getLocaleCode();
    final l10n = _getLocalizations(localeCode);
    
    // Get today's victories
    final victories = await PreferencesService.getTodayVictories();
    final unaccomplishedVictories = victories.where((v) => !v.isAccomplished).toList();
    
    // If all victories are accomplished, don't schedule reminders
    if (unaccomplishedVictories.isEmpty) {
      await cancelDayReminders();
      return;
    }

    final random = Random();
    final userName = await PreferencesService.getUserName();
    final name = userName ?? _defaultNameForLocale(localeCode);

    // First notification at 12 PM
    final selectedVictory1 = unaccomplishedVictories[random.nextInt(unaccomplishedVictories.length)];
    final victoryText1 = getVictoryReminderTextByLocale(localeCode, selectedVictory1.id);
    
    await _notifications.zonedSchedule(
      2,
      l10n.notifReminder,
      l10n.notifReminderBody(name, victoryText1),
      _nextInstanceOf12PM(),
      NotificationDetails(
        android: AndroidNotificationDetails(
          'day_reminder',
          l10n.notifChannelDayReminderName,
          channelDescription: l10n.notifChannelDayReminderDescription,
          importance: Importance.high,
          priority: Priority.high,
          actions: [
            AndroidNotificationAction(
              _actionMarkDone,
              l10n.notifActionDone,
              showsUserInterface: true,
            ),
          ],
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          categoryIdentifier: 'DAY_REMINDER',
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: '$_dayReminderNotificationType|${selectedVictory1.id}',
    );

    // Second notification at 5 PM
    final remainingVictories = unaccomplishedVictories
        .where((v) => v.id != selectedVictory1.id)
        .toList();
    final selectedVictory2 = remainingVictories.isNotEmpty
        ? remainingVictories[random.nextInt(remainingVictories.length)]
        : unaccomplishedVictories[random.nextInt(unaccomplishedVictories.length)];
    final victoryText2 = getVictoryReminderTextByLocale(localeCode, selectedVictory2.id);

    await _notifications.zonedSchedule(
      3,
      l10n.notifReminder,
      l10n.notifReminderBody(name, victoryText2),
      _nextInstanceOf5PM(),
      NotificationDetails(
        android: AndroidNotificationDetails(
          'day_reminder',
          l10n.notifChannelDayReminderName,
          channelDescription: l10n.notifChannelDayReminderDescription,
          importance: Importance.high,
          priority: Priority.high,
          actions: [
            AndroidNotificationAction(
              _actionMarkDone,
              l10n.notifActionDone,
              showsUserInterface: true,
            ),
          ],
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          categoryIdentifier: 'DAY_REMINDER',
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: '$_dayReminderNotificationType|${selectedVictory2.id}',
    );
    
    debugPrint('✅ Scheduled day reminders: 12PM for victory ${selectedVictory1.id}, 5PM for victory ${selectedVictory2.id}');
  }

  static tz.TZDateTime _nextInstanceOf12PM() {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      12,
      0,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    return scheduledDate;
  }

  static tz.TZDateTime _nextInstanceOf5PM() {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      17,
      0,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    return scheduledDate;
  }

  static Future<void> cancelDayReminders() async {
    await _notifications.cancel(2);
    await _notifications.cancel(3);
  }

  static Future<void> showTestNotification() async {
    // Get locale and localizations
    final localeCode = await _getLocaleCode();
    final l10n = _getLocalizations(localeCode);
    
    // Get user name
    final userName = await PreferencesService.getUserName();
    final name = userName ?? _defaultNameForLocale(localeCode);
    
    // Get quote of the day
    final quote = await _getCurrentQuote();
    
    // Get today's victories for reminders
    final victories = await PreferencesService.getTodayVictories();
    final unaccomplishedVictories = victories.where((v) => !v.isAccomplished).toList();
    final random = Random();
    
    // If all victories are accomplished, use all victories
    final availableVictories = unaccomplishedVictories.isNotEmpty 
        ? unaccomplishedVictories 
        : victories;
    
    // Select two different victories for reminders
    final selectedVictory1 = availableVictories[random.nextInt(availableVictories.length)];
    final victoryText1 = getVictoryReminderTextByLocale(localeCode, selectedVictory1.id);
    
    final remainingVictories = availableVictories
        .where((v) => v.id != selectedVictory1.id)
        .toList();
    final selectedVictory2 = remainingVictories.isNotEmpty
        ? remainingVictories[random.nextInt(remainingVictories.length)]
        : selectedVictory1;
    final victoryText2 = getVictoryReminderTextByLocale(localeCode, selectedVictory2.id);
    
    // 1. Morning notification (quote of the day)
    await _notifications.show(
      998, // Different ID to not interfere with scheduled notifications
      l10n.notifGoodMorning(name),
      l10n.notifQuoteOfDay(quote),
      NotificationDetails(
        android: AndroidNotificationDetails(
          'morning_quote',
          l10n.notifChannelMorningName,
          channelDescription: l10n.notifChannelMorningDescription,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: _morningNotificationType,
    );
    
    // Wait a bit before showing the next notification
    await Future.delayed(const Duration(milliseconds: 500));
    
    // 2. Day reminder at 12 PM
    await _notifications.show(
      997, // Different ID to not interfere with scheduled notifications
      l10n.notifReminder,
      l10n.notifReminderBody(name, victoryText1),
      NotificationDetails(
        android: AndroidNotificationDetails(
          'day_reminder',
          l10n.notifChannelDayReminderName,
          channelDescription: l10n.notifChannelDayReminderDescription,
          importance: Importance.high,
          priority: Priority.high,
          actions: [
            AndroidNotificationAction(
              _actionMarkDone,
              l10n.notifActionDone,
              showsUserInterface: true,
            ),
          ],
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          categoryIdentifier: 'DAY_REMINDER',
        ),
      ),
      payload: '$_dayReminderNotificationType|${selectedVictory1.id}',
    );
    
    // Wait a bit before showing the next notification
    await Future.delayed(const Duration(milliseconds: 500));
    
    // 3. Day reminder at 5 PM
    await _notifications.show(
      996, // Different ID to not interfere with scheduled notifications
      l10n.notifReminder,
      l10n.notifReminderBody(name, victoryText2),
      NotificationDetails(
        android: AndroidNotificationDetails(
          'day_reminder',
          l10n.notifChannelDayReminderName,
          channelDescription: l10n.notifChannelDayReminderDescription,
          importance: Importance.high,
          priority: Priority.high,
          actions: [
            AndroidNotificationAction(
              _actionMarkDone,
              l10n.notifActionDone,
              showsUserInterface: true,
            ),
          ],
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          categoryIdentifier: 'DAY_REMINDER',
        ),
      ),
      payload: '$_dayReminderNotificationType|${selectedVictory2.id}',
    );
    
    // Wait a bit before showing the next notification
    await Future.delayed(const Duration(milliseconds: 500));
    
    // 4. Evening notification (daily reminder)
    await _notifications.show(
      999, // Different ID to not interfere with scheduled notifications
      l10n.notifFinishDay,
      l10n.notifFinishDayBody(name),
      NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_reminder',
          l10n.notifChannelDailyName,
          channelDescription: l10n.notifChannelDailyDescription,
          importance: Importance.high,
          priority: Priority.high,
          actions: [
            AndroidNotificationAction(
              _actionCompleteNow,
              l10n.notifFinishNow,
              showsUserInterface: true,
            ),
          ],
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          categoryIdentifier: 'EVENING_REMINDER',
        ),
      ),
      payload: _eveningNotificationType,
    );
  }
  
  /// Debug method to check pending notifications
  static Future<void> debugPrintPendingNotifications() async {
    final pendingNotifications = await _notifications.pendingNotificationRequests();
    debugPrint('📋 Pending notifications (${pendingNotifications.length}):');
    if (pendingNotifications.isEmpty) {
      debugPrint('  ⚠️ No pending notifications scheduled!');
    } else {
      for (var notification in pendingNotifications) {
        debugPrint('  • ID ${notification.id}: ${notification.title}');
        debugPrint('    Body: ${notification.body}');
        debugPrint('    Payload: ${notification.payload}');
      }
    }
  }

  /// Check if exact alarms are allowed (Android 12+)
  static Future<bool> canScheduleExactAlarms() async {
    final androidPlugin = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    
    if (androidPlugin != null) {
      final canSchedule = await androidPlugin.canScheduleExactNotifications();
      debugPrint('📱 Can schedule exact alarms: $canSchedule');
      return canSchedule ?? false;
    }
    
    return true; // iOS or other platforms
  }

  /// Request exact alarm permission (Android 12+)
  static Future<bool> requestExactAlarmPermission() async {
    final androidPlugin = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    
    if (androidPlugin != null) {
      final result = await androidPlugin.requestExactAlarmsPermission();
      debugPrint('📱 Exact alarm permission result: $result');
      return result ?? false;
    }
    
    return true; // iOS or other platforms
  }

  static Future<void> scheduleReengagementNotification() async {
    final enabled = await PreferencesService.areNotificationsEnabled();
    if (!enabled) return;

    await cancelReengagementNotification();
    final localeCode = await _getLocaleCode();
    final l10n = _getLocalizations(localeCode);
    final when = tz.TZDateTime.now(tz.local).add(const Duration(days: 3));

    await _notifications.zonedSchedule(
      _reengagementNotificationId,
      l10n.reengagementTitle,
      l10n.reengagementBody,
      when,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_reminder',
          l10n.notifChannelDailyName,
          channelDescription: l10n.notifChannelDailyDescription,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  static Future<void> cancelReengagementNotification() async {
    await _notifications.cancel(_reengagementNotificationId);
  }

  /// Debug method to test scheduled notifications - schedules one for 1 minute from now
  static Future<void> debugScheduleTestNotification() async {
    try {
      // First check if we can schedule exact alarms
      final canSchedule = await canScheduleExactAlarms();
      if (!canSchedule) {
        debugPrint('⚠️ Cannot schedule exact alarms! Requesting permission...');
        final granted = await requestExactAlarmPermission();
        if (!granted) {
          debugPrint('❌ Exact alarm permission denied!');
          return;
        }
      }
      
      final now = tz.TZDateTime.now(tz.local);
      final scheduledTime = now.add(const Duration(minutes: 1));
      
      debugPrint('🧪 Current time: $now');
      debugPrint('🧪 Scheduling TEST notification for $scheduledTime (in 1 minute)');
      
      await _notifications.zonedSchedule(
        9999, // Test notification ID
        '🧪 Test Notification',
        'This is a TEST scheduled notification! Time: ${scheduledTime.hour}:${scheduledTime.minute}',
        scheduledTime,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'test_channel',
            'Test Channel',
            channelDescription: 'Channel for testing scheduled notifications',
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            enableVibration: true,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      
      debugPrint('✅ Test notification scheduled successfully for $scheduledTime');
      
      // Print pending notifications after scheduling
      await debugPrintPendingNotifications();
    } catch (e, stackTrace) {
      debugPrint('❌ CRITICAL ERROR scheduling test notification: $e');
      debugPrint(stackTrace.toString());
      // Re-throw to let the UI know something went wrong
      throw Exception('Failed to schedule notification: $e');
    }
  }
}


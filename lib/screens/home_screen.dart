import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/victory_card.dart';
import '../models/victory_repository.dart';
import '../models/emotion.dart';
import '../models/theme_config.dart';
import '../models/day_entry.dart';

import '../widgets/victory_card_widget.dart';
import 'day_completion_screen.dart';
import '../widgets/today_history_toggle.dart';
import '../widgets/history_view.dart';

import '../widgets/daily_quote_card.dart';
import '../widgets/home_tree_widget.dart';
import 'settings_screen.dart';
import 'charts_screen.dart';
import '../services/preferences_service.dart';
import '../services/notification_service.dart';
import '../services/database_service.dart';
import '../services/analytics_service.dart';
import '../app_navigator.dart';
import '../utils/quotes_data.dart';
import '../l10n/app_localizations.dart';
import '../utils/region_utils.dart';

class HomeScreen extends StatefulWidget {
  final AppTheme currentTheme;
  final ValueChanged<AppTheme> onThemeChanged;
  final Locale? currentLocale;
  final ValueChanged<Locale?> onLocaleChanged;

  const HomeScreen({
    super.key,
    required this.currentTheme,
    required this.onThemeChanged,
    this.currentLocale,
    required this.onLocaleChanged,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  late List<VictoryCard> _victories;
  late PageController _pageController;
  ViewMode _currentView = ViewMode.today;
  bool _isDayCompleted = false;
  // final List<String> _dailyQuotes = dailyQuotes; // Removed, using getDailyQuotes dynamically
  String _todaysQuote = "";

  /// Tracks the last "yyyy-mm-dd" day-of-yesterday that the user was already
  /// prompted (or declined) to complete. Prevents the DayCompletionScreen from
  /// re-opening every time the app is resumed.
  String? _yesterdayPromptDismissedFor;

  bool _analyticsConsentScheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _victories = VictoryRepository.defaultVictories;
    _pageController = PageController(initialPage: 0);
    _restoreYesterdayPromptDismissed();
    _checkAndResetVictories();
    _checkDayCompletion();
    _checkYesterdayEmotion(); // Check if yesterday needs emotion
    _setupNotificationCallback();
    _refreshMorningNotification();
    // Track screen view
    AnalyticsService.instance.logScreenView(screenName: 'home');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeShowAnalyticsConsent();
    });
  }

  Future<void> _maybeShowAnalyticsConsent() async {
    if (_analyticsConsentScheduled) return;
    if (!mounted) return;
    final consent = await PreferencesService.getAnalyticsConsent();
    final cc = PlatformDispatcher.instance.locale.countryCode;
    if (!isEuOrEeaCountryCode(cc)) return;
    if (consent != null) return;
    _analyticsConsentScheduled = true;
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.analyticsConsentTitle),
        content: SingleChildScrollView(
          child: Text(l10n.analyticsConsentBody),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.analyticsConsentDecline),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.analyticsConsentAccept),
          ),
        ],
      ),
    );
    if (!mounted || result == null) return;
    await PreferencesService.setAnalyticsConsent(result);
    await AnalyticsService.instance.setAnalyticsCollectionEnabled(result);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadDailyQuote();
  }

  @override
  void didUpdateWidget(HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentLocale != oldWidget.currentLocale) {
      _loadDailyQuote();
    }
  }


  void _setupNotificationCallback() {
    // Définir le callback pour gérer les clics sur les notifications
    NotificationService.onNotificationTappedCallback = () {
      // Naviguer vers l'écran de complétion avec les victoires actuelles
      final navigator = navigatorKey.currentState;
      if (navigator != null && mounted) {
        navigator.push(
          MaterialPageRoute(
            builder: (context) => DayCompletionScreen(
              victories: _victories,
              onComplete: _completeDay,
            ),
          ),
        );
      }
    };
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    // Nettoyer le callback
    NotificationService.onNotificationTappedCallback = null;
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // Vérifier si on doit réinitialiser quand l'app revient au premier plan
    if (state == AppLifecycleState.resumed) {
      _checkAndResetVictories();
      _checkDayCompletion();
      _checkYesterdayEmotion(); // Check if yesterday needs emotion
      _refreshMorningNotification();
      // Recharger les victoires pour refléter les changements depuis les notifications
      _reloadVictories();
      _loadDailyQuote();
    }
  }
  
  Future<void> _reloadVictories() async {
    final savedVictories = await PreferencesService.getTodayVictories();
    if (mounted) {
      setState(() {
        _victories = savedVictories;
      });
    }
  }
  
  Future<void> _loadDailyQuote() async {
    final languageCode = widget.currentLocale?.languageCode ?? 
        Localizations.localeOf(context).languageCode;
    
    // Get available quotes
    final quotes = getDailyQuotes(languageCode);
    if (quotes.isEmpty) return;
    
    // Get saved order
    var order = await PreferencesService.getQuoteOrder(languageCode);
    
    // Initialize or re-initialize if length changed
    if (order == null || order.length != quotes.length) {
      // Create new shuffled order
      order = List<int>.generate(quotes.length, (i) => i);
      order.shuffle();
      await PreferencesService.saveQuoteOrder(languageCode, order);
      // Reset index to start from beginning of new order
      await PreferencesService.saveCurrentQuoteIndex(languageCode, 0);
    }
    
    // Check if we need to advance the quote (new day)
    final lastShownDate = await PreferencesService.getQuoteLastShownDate();
    final now = DateTime.now();
    var currentIndex = await PreferencesService.getCurrentQuoteIndex(languageCode);
    
    final isSameDay = lastShownDate != null && 
        lastShownDate.year == now.year && 
        lastShownDate.month == now.month && 
        lastShownDate.day == now.day;
        
    if (!isSameDay) {
      if (lastShownDate != null) {
        // Prepare next quote for the new day
        currentIndex = (currentIndex + 1) % quotes.length;
        await PreferencesService.saveCurrentQuoteIndex(languageCode, currentIndex);
      }
      // Update last shown date to today
      await PreferencesService.saveQuoteLastShownDate(now);
    }
    
    // Get the quote
    if (currentIndex >= order.length) {
      currentIndex = 0; // Safety fallback
    }
    
    final quoteIndex = order[currentIndex];
    final quote = quotes[quoteIndex];
    
    if (mounted) {
      setState(() {
        _todaysQuote = quote;
      });
    }
  }


  Future<void> _refreshMorningNotification() async {
    // Reprogrammer les notifications pour mettre à jour la citation du jour et le nom de l'utilisateur
    final enabled = await PreferencesService.areNotificationsEnabled();
    if (enabled) {
      await NotificationService.scheduleMorningNotification();
      await NotificationService.scheduleDailyNotification();
      await NotificationService.scheduleDayReminders();
    }
  }

  Future<void> _checkAndResetVictories() async {
    final shouldReset = await PreferencesService.shouldResetVictories();
    
    if (shouldReset) {
      // Before resetting, save the previous day's victories if they exist
      final lastResetDate = await PreferencesService.getLastResetDate();
      final savedVictories = await PreferencesService.getTodayVictories();
      
      // Only save if we have a valid previous date and some victories were accomplished
      if (lastResetDate != null) {
        final accomplishedVictories = savedVictories.where((v) => v.isAccomplished).toList();
        
        // We should check if an entry already exists for this date (e.g. manually completed)
        final history = await PreferencesService.getHistory();
        final existingIndex = history.indexWhere((e) =>
            e.date.year == lastResetDate.year &&
            e.date.month == lastResetDate.month &&
            e.date.day == lastResetDate.day);
            
        DayEntry entryToSave;
        
        if (existingIndex >= 0) {
          // Entry exists (maybe user did manual check-in), update victories but keep emotion/comment
          final existingEntry = history[existingIndex];
          entryToSave = DayEntry(
            date: existingEntry.date,
            emotion: existingEntry.emotion,
            comment: existingEntry.comment,
            victoryCards: accomplishedVictories, // Update with latest state
          );
          debugPrint('📝 Updating existing entry for ${lastResetDate.toString().substring(0, 10)}');
        } else {
          // No entry exists, create a new one (auto-save at midnight)
          entryToSave = DayEntry(
            date: lastResetDate,
            emotion: null, // No emotion recorded
            comment: null,
            victoryCards: accomplishedVictories,
          );
          debugPrint('📝 Creating new empty entry for ${lastResetDate.toString().substring(0, 10)} with ${accomplishedVictories.length} victories');
        }
        
        // Save locally only - Firebase sync happens at end of day
        await PreferencesService.saveDayEntry(entryToSave);
        debugPrint('✅ Saved locally (Firebase sync at end of day)');
      }

      final category = await PreferencesService.getAppCategory();
      final initialVictories = category != null 
          ? VictoryRepository.getVictoriesForCategory(category)
          : VictoryRepository.defaultVictories;

      if (mounted) {
        setState(() {
          _victories = initialVictories;
        });
      }
      
      await PreferencesService.setLastResetDate(DateTime.now());
      await PreferencesService.saveTodayVictories(_victories);
      // Reprogrammer les rappels de la journée
      await NotificationService.scheduleDayReminders();
    } else {
      // Charger les victoires sauvegardées localement
      final savedVictories = await PreferencesService.getTodayVictories();
      if (mounted) {
        setState(() {
          _victories = savedVictories;
        });
      }
    }
  }


  Future<void> _checkDayCompletion() async {
    // Check from local storage (no Firebase needed)
    final history = await PreferencesService.getHistory();
    final now = DateTime.now();
    final todayEntry = history.where((e) =>
      e.date.year == now.year &&
      e.date.month == now.month &&
      e.date.day == now.day
    ).firstOrNull;
    
    if (mounted) {
      setState(() {
        // Day is completed if we have an entry with an emotion
        _isDayCompleted = todayEntry?.emotion != null;
      });
    }
  }

  Future<void> _restoreYesterdayPromptDismissed() async {
    final stored = await PreferencesService.getYesterdayPromptDismissedFor();
    if (stored != null && mounted) {
      _yesterdayPromptDismissedFor = stored;
    }
  }

  Future<void> _checkYesterdayEmotion() async {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final yesterdayKey =
        '${yesterday.year}-${yesterday.month}-${yesterday.day}';

    if (_yesterdayPromptDismissedFor == yesterdayKey) return;

    final history = await PreferencesService.getHistory();
    final yesterdayEntry = history.where((e) =>
      e.date.year == yesterday.year &&
      e.date.month == yesterday.month &&
      e.date.day == yesterday.day
    ).firstOrNull;

    if (yesterdayEntry != null && yesterdayEntry.emotion == null) {
      _yesterdayPromptDismissedFor = yesterdayKey;
      await PreferencesService.setYesterdayPromptDismissedFor(yesterdayKey);
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) {
        _navigateToYesterdayCompletion(yesterdayEntry);
      }
    }
  }

  void _navigateToYesterdayCompletion(DayEntry yesterdayEntry) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => DayCompletionScreen(
          victories: yesterdayEntry.victoryCards.isEmpty 
              ? VictoryRepository.defaultVictories 
              : yesterdayEntry.victoryCards,
          onComplete: (emotion, comment) async {
            final updatedEntry = DayEntry(
              date: yesterdayEntry.date,
              emotion: emotion,
              comment: comment.isEmpty ? null : comment,
              victoryCards: yesterdayEntry.victoryCards,
            );
            
            // Save locally first
            await PreferencesService.saveDayEntry(updatedEntry);
            
            // Sync to Firebase (this is an end-of-day action)
            final user = FirebaseAuth.instance.currentUser;
            if (user != null) {
              await DatabaseService().saveDayEntry(user.uid, updatedEntry);
            }
          },
          targetDate: yesterdayEntry.date,
          showBackWarning: true, // Show warning if user tries to go back without setting emotion
        ),
      ),
    );
  }


  void _onViewModeChanged(ViewMode mode) {
    setState(() {
      _currentView = mode;
    });
    int pageIndex = 0;
    if (mode == ViewMode.history) {
      pageIndex = 1;
    }

    _pageController.animateToPage(
      pageIndex,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _onPageChanged(int index) {
    setState(() {
      if (index == 0) {
        _currentView = ViewMode.today;
        // Reload victories when switching back to today view
        // This ensures we see the latest state after deleting victories from history
        _reloadVictories();
      } else if (index == 1) {
        _currentView = ViewMode.history;
      }
    });
  }

  void _navigateToSettings() async {
    // Track settings opened
    AnalyticsService.instance.logEvent(
      name: AnalyticsEvents.settingsOpened,
    );

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SettingsScreen(
          currentTheme: widget.currentTheme,
          onThemeChanged: widget.onThemeChanged,
          currentLocale: widget.currentLocale,
          onLocaleChanged: widget.onLocaleChanged,
        ),
      ),
    );
    
    // Reload victories when returning from settings (in case category changed)
    _reloadVictories();
  }

  void _toggleVictory(int index) async {
    // Only allow checking victories, not unchecking
    // Victories can only be removed via deletion from History page
    if (_victories[index].isAccomplished) {
      // Already accomplished, don't allow unchecking
      return;
    }

    // Use immutable pattern - create new list with updated victory
    setState(() {
      final updatedVictory = _victories[index].copyWith(
        isAccomplished: true,
        timestamp: DateTime.now(),
      );
      _victories = List<VictoryCard>.from(_victories);
      _victories[index] = updatedVictory;
    });

    // Track activity completion
    await AnalyticsService.instance.logEvent(
      name: AnalyticsEvents.activityCompleted,
      parameters: {
        AnalyticsParams.activityType: _victories[index].id,
        AnalyticsParams.victoryCount: _victories.where((v) => v.isAccomplished).length,
      },
    );

    // Sauvegarder les victoires localement (sync Firebase seulement en fin de journée)
    await PreferencesService.saveTodayVictories(_victories);

    // Update today's entry in history so History view reflects the victories
    // AND so TreeProgressionService.applyTodayProgress() can read them.
    final now = DateTime.now();
    final history = await PreferencesService.getHistory();
    final todayEntryIndex = history.indexWhere((e) =>
      e.date.year == now.year &&
      e.date.month == now.month &&
      e.date.day == now.day
    );

    final accomplishedVictories = _victories.where((v) => v.isAccomplished).toList();

    if (todayEntryIndex >= 0) {
      final existingEntry = history[todayEntryIndex];
      final updatedEntry = DayEntry(
        date: existingEntry.date,
        emotion: existingEntry.emotion,
        comment: existingEntry.comment,
        victoryCards: accomplishedVictories,
      );
      await PreferencesService.saveDayEntry(updatedEntry);
    } else if (accomplishedVictories.isNotEmpty) {
      final newEntry = DayEntry(
        date: now,
        emotion: null,
        comment: null,
        victoryCards: accomplishedVictories,
      );
      await PreferencesService.saveDayEntry(newEntry);
    }

    // The HomeTreeWidget observes victoryCount changes via didUpdateWidget
    // and calls TreeProgressionService.applyTodayProgress() itself, which
    // awards leaves / streak / flower tokens idempotently based on today's
    // DayEntry we just saved above.
    if (mounted) {
      setState(() {});
    }

    // Reprogrammer les rappels si nécessaire
    await NotificationService.scheduleDayReminders();
  }

  void _showEmotionCheckin() {
    // Track mood selector opened
    AnalyticsService.instance.logEvent(
      name: AnalyticsEvents.moodSelectorOpened,
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => DayCompletionScreen(
          victories: _victories,
          onComplete: _completeDay,
        ),
      ),
    );
  }

  void _completeDay(Emotion emotion, String comment) async {
    final accomplishedCount =
        _victories.where((v) => v.isAccomplished).length;

    // Récupérer les victoires accomplies
    final accomplishedVictories =
        _victories.where((v) => v.isAccomplished).toList();

    // Créer l'entrée d'historique
    final dayEntry = DayEntry(
      date: DateTime.now(),
      emotion: emotion,
      comment: comment.isEmpty ? null : comment,
      victoryCards: accomplishedVictories,
    );

    // Track mood selected
    await AnalyticsService.instance.logEvent(
      name: AnalyticsEvents.moodSelected,
      parameters: {
        AnalyticsParams.mood: emotion.emoji,
        AnalyticsParams.victoryCount: accomplishedCount,
      },
    );

    // Track daily goal completed
    await AnalyticsService.instance.logEvent(
      name: AnalyticsEvents.dailyGoalCompleted,
      parameters: {
        AnalyticsParams.victoryCount: accomplishedCount,
        AnalyticsParams.mood: emotion.emoji,
      },
    );

    // === END OF DAY SYNC POINT ===
    // Save locally first
    await PreferencesService.saveDayEntry(dayEntry);
    debugPrint('✅ Saved day entry locally');
    
    // Sync to Firebase (end of day is the sync point)
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      // 1. Save today's entry to Firebase
      await DatabaseService().saveDayEntry(user.uid, dayEntry);
      debugPrint('☁️ Synced day entry to Firebase');
      
      // 2. Sync tree state to Firebase
      final treeState = await PreferencesService.getTreeState();
      if (treeState != null) {
        await DatabaseService().saveTreeState(user.uid, treeState);
        debugPrint('☁️ Synced tree state to Firebase');
      }
      
      // 3. Sync any locally-edited history entries (regardless of age) to
      //    Firestore. The dirty-set is computed from each entry's
      //    `lastModifiedAt` versus the per-user `lastSyncedAt` watermark.
      final localHistory = await PreferencesService.getHistory();
      await DatabaseService().syncDirtyEntries(user.uid, localHistory);
    }
    
    if (mounted) {
      setState(() {
        _isDayCompleted = true;
      });
    }

    // Ne pas réinitialiser les victoires - elles seront réinitialisées à minuit
    // Les victoires restent telles quelles après avoir terminé la journée

    // Afficher le message de félicitations
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.congratulationsMessage(accomplishedCount, accomplishedCount > 1 ? 's' : ''),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w400,
              color: Theme.of(context).colorScheme.onTertiary,
            ),
          ),
          backgroundColor: Theme.of(context).colorScheme.tertiary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          duration: const Duration(seconds: 3),
          elevation: 1,
        ),
      );
    }
  }

  String get _currentQuote {
    if (_todaysQuote.isNotEmpty) {
      return _todaysQuote;
    }
    // Fallback while loading
    final locale = widget.currentLocale?.languageCode ?? 
        Localizations.localeOf(context).languageCode;
    return getDailyQuotes(locale).first;
  }


  Widget _buildTodayView() {
    final theme = Theme.of(context);
    
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(20.0),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Citation du jour
              // Citation du jour
              DailyQuoteCard(quote: _currentQuote),
              
              // Arbre de croissance
              HomeTreeWidget(
                victoryCount: _victories.where((v) => v.isAccomplished).length,
              ),

              // Titre Victoires
              // Titre Victoires
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  children: [
                    Icon(
                      Icons.star_rounded,
                      color: theme.colorScheme.secondary,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      AppLocalizations.of(context)!.victoriesTitle,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ]),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 0.8, // Adjusted for new card design
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                return VictoryCardWidget(
                  key: ValueKey(_victories[index].id),
                  card: _victories[index],
                  onTap: () => _toggleVictory(index),
                );
              },
              childCount: _victories.length,
            ),
          ),
        ),
        const SliverToBoxAdapter(
          child: SizedBox(height: 100), // Espace pour le FAB
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final backgroundPath = theme.extension<AppThemeAttributes>()?.backgroundPath;
    
    return Scaffold(
      body: Stack(
        children: [
          // Background image for seasonal themes
          if (backgroundPath != null)
            Positioned.fill(
              child: Image.asset(
                backgroundPath,
                fit: BoxFit.fill,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: theme.scaffoldBackgroundColor,
                  );
                },
              ),
            ),
          // Main content
          SafeArea(
            child: Column(
              children: [
                // Toggle central
                Center(
                  child: TodayHistoryToggle(
                    selectedMode: _currentView,
                    onModeChanged: _onViewModeChanged,
                  ),
                ),
                // PageView pour basculer entre les vues
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: _onPageChanged,
                    children: [
                      _buildTodayView(),
                      HistoryView(
                        onHistoryChanged: () {
                          // Reload victories when history changes (e.g., when a victory is deleted)
                          // This will trigger a rebuild, and the tree widget will reload
                          // its state and resources when victoryCount changes
                          _reloadVictories();
                        },
                      ),

                    ],
                  ),
                ),
              ],
            ),
          ),
          // Floating chart button
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 16,
            child: Semantics(
              label: AppLocalizations.of(context)!.statsTooltip,
              button: true,
              child: GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const ChartsScreen(),
                  ),
                );
              },
              child: Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.primary.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(12),
                child: Icon(
                  Icons.bar_chart_rounded,
                  color: theme.colorScheme.onPrimary,
                  size: 24,
                ),
              ),
            ),
            ),
          ),
          // Floating profile button
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            right: 16,
            child: Semantics(
              label: AppLocalizations.of(context)!.settingsTooltip,
              button: true,
              child: GestureDetector(
              onTap: _navigateToSettings,
              child: Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.9),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.primary.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(12),
                child: _buildProfileImage(theme),
              ),
            ),
            ),
          ),
        ],
      ),
      floatingActionButton: _shouldShowEndDayButton()
          ? FloatingActionButton.extended(
              onPressed: _showEmotionCheckin,
              tooltip: AppLocalizations.of(context)!.endDayTooltip,
              icon: const Icon(Icons.check_circle_outline),
              label: Text(AppLocalizations.of(context)!.endDayLabel),
            )
          : null,
    );
  }

  bool _shouldShowEndDayButton() {
    if (_currentView != ViewMode.today) return false;
    if (_isDayCompleted) return false;
    return true;
  }

  Widget _buildProfileImage(ThemeData theme) {
    final user = FirebaseAuth.instance.currentUser;
    if (user?.photoURL != null) {
      return CircleAvatar(
        radius: 12,
        backgroundImage: NetworkImage(user!.photoURL!),
        backgroundColor: Colors.transparent,
      );
    }
    return Icon(
      Icons.person,
      color: theme.colorScheme.onPrimary,
      size: 24,
    );
  }
}

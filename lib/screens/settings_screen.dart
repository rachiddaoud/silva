import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/theme_config.dart';
import '../models/app_category.dart';
import '../models/victory_repository.dart';
import '../services/preferences_service.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../services/analytics_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
import 'home_screen.dart';
import '../l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../utils/region_utils.dart';


class SettingsScreen extends StatefulWidget {
  final AppTheme currentTheme;
  final ValueChanged<AppTheme> onThemeChanged;
  final Locale? currentLocale;
  final ValueChanged<Locale?> onLocaleChanged;

  const SettingsScreen({
    super.key,
    required this.currentTheme,
    required this.onThemeChanged,
    this.currentLocale,
    required this.onLocaleChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  bool _soundEnabled = true;
  bool _hapticEnabled = true;
  int _morningReminderMins = 9 * 60;
  int _eveningReminderMins = 22 * 60;
  bool _analyticsCollectionEnabled = true;
  String? _userName;
  String? _photoURL;
  DateTime? _dateOfBirth;
  AppCategory? _currentCategory;
  late AppTheme _currentTheme;
  late Locale? _currentLocale;

  @override
  void initState() {
    super.initState();
    _currentTheme = widget.currentTheme;
    _currentLocale = widget.currentLocale;
    _loadData();
    // Track screen view and profile viewed
    AnalyticsService.instance.logScreenView(screenName: 'settings');
    AnalyticsService.instance.logEvent(name: AnalyticsEvents.profileViewed);
  }

  Future<void> _loadData() async {
    final enabled = await PreferencesService.areNotificationsEnabled();
    final soundEnabled = await PreferencesService.getSoundEnabled();
    final hapticEnabled = await PreferencesService.getHapticEnabled();
    final user = FirebaseAuth.instance.currentUser;
    final name = user?.displayName ?? await PreferencesService.getUserName();
    final photoURL = user?.photoURL;
    final dob = await PreferencesService.getDateOfBirth();
    final category = await PreferencesService.getAppCategory();
    final morningMins =
        await PreferencesService.getMorningReminderMinutesFromMidnight();
    final eveningMins =
        await PreferencesService.getEveningReminderMinutesFromMidnight();
    final consent = await PreferencesService.getAnalyticsConsent();
    final eu = isEuOrEeaCountryCode(
      PlatformDispatcher.instance.locale.countryCode,
    );
    setState(() {
      _notificationsEnabled = enabled;
      _soundEnabled = soundEnabled;
      _hapticEnabled = hapticEnabled;
      _userName = name;
      _photoURL = photoURL;
      _dateOfBirth = dob;
      _currentCategory = category;
      _morningReminderMins = morningMins;
      _eveningReminderMins = eveningMins;
      _analyticsCollectionEnabled = consent ?? !eu;
    });
  }

  int? _calculateAge(DateTime? dateOfBirth) {
    if (dateOfBirth == null) return null;
    final now = DateTime.now();
    int age = now.year - dateOfBirth.year;
    if (now.month < dateOfBirth.month ||
        (now.month == dateOfBirth.month && now.day < dateOfBirth.day)) {
      age--;
    }
    return age;
  }

  Future<void> _toggleNotifications(bool value) async {
    // Track reminder toggled
    await AnalyticsService.instance.logEvent(
      name: AnalyticsEvents.reminderToggled,
      parameters: {
        AnalyticsParams.reminderType: 'all',
        'enabled': value.toString(),
      },
    );

    setState(() {
      _notificationsEnabled = value;
    });
    await PreferencesService.setNotificationsEnabled(value);
    if (value) {
      await NotificationService.scheduleAllRecurringNotifications();
    } else {
      await NotificationService.cancelDailyNotification();
      await NotificationService.cancelMorningNotification();
      await NotificationService.cancelDayReminders();
      await NotificationService.cancelReengagementNotification();
    }
  }

  String _formatReminderMinutes(int mins) {
    final t = TimeOfDay(hour: mins ~/ 60, minute: mins % 60);
    final loc = MaterialLocalizations.of(context);
    return loc.formatTimeOfDay(t);
  }

  Future<void> _pickMorningReminderTime() async {
    final initial = TimeOfDay(
      hour: _morningReminderMins ~/ 60,
      minute: _morningReminderMins % 60,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    final m = picked.hour * 60 + picked.minute;
    await PreferencesService.setMorningReminderMinutesFromMidnight(m);
    setState(() => _morningReminderMins = m);
    if (_notificationsEnabled) {
      await NotificationService.scheduleMorningNotification();
    }
  }

  Future<void> _pickEveningReminderTime() async {
    final initial = TimeOfDay(
      hour: _eveningReminderMins ~/ 60,
      minute: _eveningReminderMins % 60,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    final m = picked.hour * 60 + picked.minute;
    await PreferencesService.setEveningReminderMinutesFromMidnight(m);
    setState(() => _eveningReminderMins = m);
    if (_notificationsEnabled) {
      await NotificationService.scheduleDailyNotification();
    }
  }

  Future<void> _exportHistory() async {
    try {
      final json = await PreferencesService.exportHistoryAsJsonString();
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/silva_history_${DateTime.now().millisecondsSinceEpoch}.json',
      );
      await file.writeAsString(json);
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)]),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.exportHistoryDone),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e')),
        );
      }
    }
  }

  Future<void> _linkGoogleToAccount() async {
    try {
      await AuthService().linkWithGoogleForCurrentUser();
      final u = FirebaseAuth.instance.currentUser;
      if (mounted) {
        setState(() {
          _photoURL = u?.photoURL;
          _userName = u?.displayName ?? _userName;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.linkAccountTitle),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e')),
        );
      }
    }
  }

  String _getLanguageName() {
    final l10n = AppLocalizations.of(context)!;
    if (_currentLocale == null) {
      return l10n.systemDefault;
    }
    switch (_currentLocale!.languageCode) {
      case 'fr':
        return l10n.french;
      case 'en':
        return l10n.english;
      case 'es':
        return l10n.spanish;
      default:
        return l10n.systemDefault;
    }
  }

  void _showThemeSelector() {
    final colorThemes = [
      AppTheme.modernPastel,
      AppTheme.babyBlue,
      AppTheme.lavender,
      AppTheme.rosePowder,
      AppTheme.mint,
      AppTheme.peach,
    ];
    
    final seasonalThemes = [
      AppTheme.spring,
      AppTheme.summer,
      AppTheme.autumn,
      AppTheme.winter,
    ];
    
    final darkThemes = [
      AppTheme.night,
      AppTheme.eclipse,
    ];
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              AppLocalizations.of(context)!.chooseTheme,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            // Color themes section
            Text(
              AppLocalizations.of(context)!.colors,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: colorThemes.map((theme) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: _buildThemeButton(theme),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 32),
            // Seasonal themes section
            Text(
              AppLocalizations.of(context)!.seasons,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: seasonalThemes.map((theme) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: _buildThemeButton(theme),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 32),
            // Dark themes section
            Text(
              AppLocalizations.of(context)!.dark,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: darkThemes.map((theme) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: _buildThemeButton(theme),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showLanguageSelector() {
    final l10n = AppLocalizations.of(context)!;
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              l10n.language,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            _buildLanguageOption(null, '🌐 ${l10n.systemDefault}'),
            const SizedBox(height: 12),
            _buildLanguageOption(const Locale('fr'), '🇫🇷 ${l10n.french}'),
            const SizedBox(height: 12),
            _buildLanguageOption(const Locale('en'), '🇬🇧 ${l10n.english}'),
            const SizedBox(height: 12),
            _buildLanguageOption(const Locale('es'), '🇪🇸 ${l10n.spanish}'),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showCategorySelector() {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => _CategorySelectorScreen(
          currentCategory: _currentCategory,
          onCategorySelected: (category) async {
            // Track category change
            await AnalyticsService.instance.logEvent(
              name: AnalyticsEvents.profileUpdated,
              parameters: {
                AnalyticsParams.category: category.name,
                'category_display_name': category.displayName,
              },
            );

            // Update category in preferences
            await PreferencesService.setAppCategory(category);
            
            // Update category in Firebase if logged in
            final user = FirebaseAuth.instance.currentUser;
            if (user != null) {
              await DatabaseService().updateUserCategory(user.uid, category);
            }

            // Update today's victories to match the new category
            final newVictories = VictoryRepository.getVictoriesForCategory(category);
            await PreferencesService.saveTodayVictories(newVictories);
            
            // Sync with Firebase if logged in
            if (user != null) {
              await DatabaseService().updateTodayVictories(user.uid, newVictories);
            }

            setState(() {
              _currentCategory = category;
            });
            
            if (!context.mounted) return;
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(AppLocalizations.of(context)!.categoryChanged),
                backgroundColor: Theme.of(context).colorScheme.secondary,
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 2),
              ),
            );
          },
        ),
      ),
    );
  }


  Widget _buildLanguageOption(Locale? locale, String label) {
    final isSelected = (_currentLocale?.languageCode == locale?.languageCode) &&
                       (_currentLocale == null && locale == null ||
                        _currentLocale != null && locale != null);
    final theme = Theme.of(context);
    
    return InkWell(
      onTap: () {
        // Track language change
        AnalyticsService.instance.logEvent(
          name: AnalyticsEvents.languageChanged,
          parameters: {
            AnalyticsParams.language: locale?.languageCode ?? 'system',
          },
        );

        widget.onLocaleChanged(locale);
        setState(() {
          _currentLocale = locale;
        });
        Navigator.pop(context);
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected 
              ? theme.colorScheme.primary.withValues(alpha: 0.1)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurface.withValues(alpha: 0.05),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface,
                ),
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: theme.colorScheme.primary,
                size: 24,
              ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildThemeButton(AppTheme appTheme) {
    final config = ThemeConfig.themes[appTheme]!;
    final isSelected = _currentTheme == appTheme;
    final theme = Theme.of(context);
    
    return GestureDetector(
      onTap: () {
        // Track theme change
        AnalyticsService.instance.logEvent(
          name: AnalyticsEvents.profileUpdated,
          parameters: {
            AnalyticsParams.theme: appTheme.toString(),
          },
        );

        widget.onThemeChanged(appTheme);
        setState(() {
          _currentTheme = appTheme;
        });
        Navigator.pop(context);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: config.primary,
              image: config.backgroundPath != null
                  ? DecorationImage(
                      image: AssetImage(config.backgroundPath!),
                      fit: BoxFit.cover,
                    )
                  : null,
              gradient: config.backgroundPath == null
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        config.primary,
                        config.secondary,
                      ],
                    )
                  : null,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isSelected
                    ? theme.colorScheme.primary
                    : Colors.transparent,
                width: 3,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Stack(
              children: [
                if (isSelected)
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(21),
                    ),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check,
                          color: theme.colorScheme.primary,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            config.name,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: theme.colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Future<void> _sendFeedback() async {
    final l10n = AppLocalizations.of(context)!;
    final emailUri = Uri(
      scheme: 'mailto',
      path: 'daoud.mohamed.rachid@gmail.com',
      query: 'subject=${Uri.encodeComponent(l10n.feedbackEmailSubject)}',
    );

    try {
      final canLaunch = await canLaunchUrl(emailUri);
      if (canLaunch) {
        await launchUrl(
          emailUri,
          mode: LaunchMode.externalApplication,
        );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.feedbackEmailError),
              backgroundColor: Theme.of(context).colorScheme.error,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error launching email: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${l10n.feedbackEmailError}: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }


  @override

  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.settingsTitle),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.arrow_back_ios_new, size: 18),
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
            child: Column(
              children: [
                // User info section
                if (_userName != null) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: theme.shadowColor.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: theme.colorScheme.primary.withValues(alpha: 0.2),
                              width: 2,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 28,
                            backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                            backgroundImage: _photoURL != null ? NetworkImage(_photoURL!) : null,
                            child: _photoURL == null ? Icon(
                              Icons.person,
                              color: theme.colorScheme.primary,
                              size: 32,
                            ) : null,
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _userName!,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (_dateOfBirth != null) ...[
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '${_calculateAge(_dateOfBirth)} ans',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                ],

                // Settings List
                _buildSettingsTile(
                  icon: Icons.category_outlined,
                  title: AppLocalizations.of(context)!.category,
                  subtitle: _currentCategory?.localizedName(context) ??
                      AppLocalizations.of(context)!.selectCategory,
                  onTap: _showCategorySelector,
                  color: _currentCategory?.color ?? theme.colorScheme.primary,
                ),
                const SizedBox(height: 16),
                _buildSettingsTile(
                  icon: Icons.palette_outlined,
                  title: AppLocalizations.of(context)!.chooseTheme, // Or "Thème" if I add it to ARB, but "chooseTheme" is close enough or I can add "themeTitle"
                  subtitle: ThemeConfig.themes[_currentTheme]!.name,
                  onTap: _showThemeSelector,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 16),
                _buildSettingsTile(
                  icon: Icons.language_rounded,
                  title: AppLocalizations.of(context)!.language,
                  subtitle: _getLanguageName(),
                  onTap: _showLanguageSelector,
                  color: theme.colorScheme.tertiary,
                ),
                const SizedBox(height: 16),
                _buildSettingsTile(
                  icon: _notificationsEnabled ? Icons.notifications_active_outlined : Icons.notifications_off_outlined,
                  title: AppLocalizations.of(context)!.notifications,
                  subtitle: _notificationsEnabled ? AppLocalizations.of(context)!.active : AppLocalizations.of(context)!.inactive,
                  color: theme.colorScheme.secondary,
                  trailing: Switch.adaptive(
                    value: _notificationsEnabled,
                    onChanged: _toggleNotifications,
                    activeThumbColor: theme.colorScheme.primary,
                  ),
                ),
                if (_notificationsEnabled) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 4),
                      child: Text(
                        AppLocalizations.of(context)!.reminderTimesTitle,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  _buildSettingsTile(
                    icon: Icons.wb_sunny_outlined,
                    title: AppLocalizations.of(context)!.morningReminderTime,
                    subtitle: _formatReminderMinutes(_morningReminderMins),
                    onTap: _pickMorningReminderTime,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 8),
                  _buildSettingsTile(
                    icon: Icons.nights_stay_outlined,
                    title: AppLocalizations.of(context)!.eveningReminderTime,
                    subtitle: _formatReminderMinutes(_eveningReminderMins),
                    onTap: _pickEveningReminderTime,
                    color: theme.colorScheme.primary,
                  ),
                ],
                const SizedBox(height: 16),
                _buildSettingsTile(
                  icon: _soundEnabled ? Icons.volume_up : Icons.volume_off,
                  title: AppLocalizations.of(context)!.soundEffects,
                  subtitle: _soundEnabled ? AppLocalizations.of(context)!.enabled : AppLocalizations.of(context)!.inactive,
                  color: theme.colorScheme.secondary,
                  trailing: Switch.adaptive(
                    value: _soundEnabled,
                    onChanged: (value) async {
                      setState(() {
                        _soundEnabled = value;
                      });
                      await PreferencesService.setSoundEnabled(value);
                    },
                    activeThumbColor: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 16),
                _buildSettingsTile(
                  icon: Icons.vibration,
                  title: AppLocalizations.of(context)!.hapticFeedback,
                  subtitle: _hapticEnabled ? AppLocalizations.of(context)!.enabled : AppLocalizations.of(context)!.inactive,
                  color: theme.colorScheme.tertiary,
                  trailing: Switch.adaptive(
                    value: _hapticEnabled,
                    onChanged: (value) async {
                      setState(() {
                        _hapticEnabled = value;
                      });
                      await PreferencesService.setHapticEnabled(value);
                    },
                    activeThumbColor: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 16),
                _buildSettingsTile(
                  icon: Icons.analytics_outlined,
                  title: AppLocalizations.of(context)!.analyticsConsentTitle,
                  color: theme.colorScheme.secondary,
                  trailing: Switch.adaptive(
                    value: _analyticsCollectionEnabled,
                    onChanged: (v) async {
                      setState(() => _analyticsCollectionEnabled = v);
                      await PreferencesService.setAnalyticsConsent(v);
                      await AnalyticsService.instance
                          .setAnalyticsCollectionEnabled(v);
                    },
                    activeThumbColor: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 16),
                _buildSettingsTile(
                  icon: Icons.bug_report_outlined,
                  title: AppLocalizations.of(context)!.testNotifications,
                  subtitle: AppLocalizations.of(context)!.sendTest,
                  color: theme.colorScheme.tertiary,
                  onTap: () async {
                    await NotificationService.showTestNotification();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(AppLocalizations.of(context)!.testNotificationsSent),
                          backgroundColor: theme.colorScheme.secondary,
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                ),
                // Debug-only tile: scheduling a 1-minute delayed notification
                // is useful to QA the background delivery path but should
                // never be visible in production builds.
                if (kDebugMode) ...[
                  const SizedBox(height: 16),
                  _buildSettingsTile(
                    icon: Icons.schedule_outlined,
                    title: 'Test Scheduled (1 min)',
                    subtitle: 'Schedule a notification for 1 minute from now',
                    color: Colors.orange,
                    onTap: () async {
                      try {
                        await NotificationService.debugScheduleTestNotification();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text(
                                  'Test notification scheduled for 1 minute from now!'),
                              backgroundColor: theme.colorScheme.secondary,
                              behavior: SnackBarBehavior.floating,
                              duration: const Duration(seconds: 3),
                            ),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: $e'),
                              backgroundColor: theme.colorScheme.error,
                              behavior: SnackBarBehavior.floating,
                              duration: const Duration(seconds: 5),
                            ),
                          );
                        }
                      }
                    },
                  ),
                ],
                const SizedBox(height: 16),
                _buildSettingsTile(
                  icon: Icons.upload_file_outlined,
                  title: AppLocalizations.of(context)!.exportHistory,
                  subtitle: AppLocalizations.of(context)!.exportHistorySubtitle,
                  color: theme.colorScheme.primary,
                  onTap: _exportHistory,
                ),
                const SizedBox(height: 16),
                _buildSettingsTile(
                  icon: Icons.feedback_outlined,
                  title: AppLocalizations.of(context)!.sendFeedback,
                  subtitle: AppLocalizations.of(context)!.sendFeedbackSubtitle,
                  color: theme.colorScheme.primary,
                  onTap: _sendFeedback,
                ),
                const SizedBox(height: 16),
                _buildSettingsTile(
                  icon: Icons.privacy_tip_outlined,
                  title: AppLocalizations.of(context)!.privacyPolicy,
                  color: theme.colorScheme.primary,
                  onTap: () => _openExternalUrl(
                    AppLocalizations.of(context)!.privacyPolicyUrl,
                  ),
                ),
                const SizedBox(height: 16),
                _buildSettingsTile(
                  icon: Icons.description_outlined,
                  title: AppLocalizations.of(context)!.termsOfServiceTitle,
                  color: theme.colorScheme.primary,
                  onTap: () => _openExternalUrl(
                    AppLocalizations.of(context)!.termsOfServiceUrl,
                  ),
                ),
                const SizedBox(height: 16),
                _buildSettingsTile(

                  icon: Icons.info_outline_rounded,
                  title: AppLocalizations.of(context)!.about,
                  color: theme.colorScheme.onSurface,
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(AppLocalizations.of(context)!.appTitle),
                        content: Text(
                          AppLocalizations.of(context)!.aboutDescription,
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(AppLocalizations.of(context)!.close),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 32),
                if (FirebaseAuth.instance.currentUser?.isAnonymous == true) ...[
                  _buildSettingsTile(
                    icon: Icons.link_rounded,
                    title: AppLocalizations.of(context)!.linkAccountTitle,
                    subtitle:
                        AppLocalizations.of(context)!.linkAccountSubtitle,
                    color: theme.colorScheme.primary,
                    onTap: _linkGoogleToAccount,
                  ),
                  const SizedBox(height: 16),
                ],
                _buildSettingsTile(
                  icon: Icons.logout_rounded,
                  title: AppLocalizations.of(context)!.logout,
                  color: theme.colorScheme.error,
                  onTap: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Text(AppLocalizations.of(context)!.logout),
                        content: Text(AppLocalizations.of(context)!.logoutConfirmation),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: Text(AppLocalizations.of(context)!.cancel),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            style: TextButton.styleFrom(
                              foregroundColor: theme.colorScheme.error,
                            ),
                            child: Text(AppLocalizations.of(context)!.logout),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true && context.mounted) {
                      await AnalyticsService.instance.logEvent(
                        name: AnalyticsEvents.logout,
                      );

                      await AuthService().signOut();
                      if (context.mounted) {
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(
                            builder: (context) => LoginScreen(
                              onLoginSuccess: () {
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                    builder: (context) => HomeScreen(
                                      currentTheme: widget.currentTheme,
                                      onThemeChanged: widget.onThemeChanged,
                                      currentLocale: widget.currentLocale,
                                      onLocaleChanged: widget.onLocaleChanged,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          (route) => false,
                        );
                      }
                    }
                  },
                ),
                const SizedBox(height: 16),
                _buildSettingsTile(
                  icon: Icons.delete_forever_outlined,
                  title: AppLocalizations.of(context)!.deleteAccount,
                  color: theme.colorScheme.error,
                  onTap: _confirmAndDeleteAccount,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openExternalUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!
                  .genericErrorWithMessage(uri.toString()),
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!
                  .genericErrorWithMessage(e.toString()),
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _confirmAndDeleteAccount() async {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteAccount),
        content: Text(l10n.deleteAccountWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
            ),
            child: Text(l10n.deleteAccountConfirm),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        if (mounted) Navigator.of(context, rootNavigator: true).pop();
        return;
      }
      final uid = user.uid;

      await DatabaseService().deleteAllUserData(uid);
      await AuthService().deleteCurrentUser();
      await PreferencesService.clearAll();
      await NotificationService.cancelDailyNotification();
      await NotificationService.cancelMorningNotification();
      await NotificationService.cancelDayReminders();

      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.deleteAccountDone),
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (context) => LoginScreen(
            onLoginSuccess: () {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (context) => HomeScreen(
                    currentTheme: widget.currentTheme,
                    onThemeChanged: widget.onThemeChanged,
                    currentLocale: widget.currentLocale,
                    onLocaleChanged: widget.onLocaleChanged,
                  ),
                ),
              );
            },
          ),
        ),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      final message = e.code == 'requires-recent-login'
          ? l10n.deleteAccountFailedReauth
          : l10n.genericErrorWithMessage(e.message ?? e.code);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: theme.colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.genericErrorWithMessage(e.toString())),
          backgroundColor: theme.colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    String? subtitle,
    VoidCallback? onTap,
    Widget? trailing,
    required Color color,
  }) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
          ),
          boxShadow: [
            BoxShadow(
              color: theme.shadowColor.withValues(alpha: 0.02),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                icon,
                color: color,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null)
              trailing
            else if (onTap != null)
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
              ),
          ],
        ),
      ),
    );
  }
}

// Category Selector Screen with circular wheel design
class _CategorySelectorScreen extends StatefulWidget {
  final AppCategory? currentCategory;
  final Future<void> Function(AppCategory) onCategorySelected;

  const _CategorySelectorScreen({
    required this.currentCategory,
    required this.onCategorySelected,
  });

  @override
  State<_CategorySelectorScreen> createState() => _CategorySelectorScreenState();
}

class _CategorySelectorScreenState extends State<_CategorySelectorScreen>
    with SingleTickerProviderStateMixin {
  AppCategory? _selectedCategory;
  late AnimationController _controller;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.currentCategory;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onCategorySelected(AppCategory category) async {
    setState(() {
      _selectedCategory = category;
    });
    HapticFeedback.selectionClick();
  }

  Future<void> _onContinue() async {
    if (_selectedCategory == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      await widget.onCategorySelected(_selectedCategory!);
    } catch (e) {
      debugPrint('Error saving category: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!
                  .genericErrorWithMessage(e.toString()),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close, color: theme.colorScheme.onSurface),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                children: [
                  Text(
                    "Où en êtes-vous dans votre cycle de sérénité ?",
                    style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "Choisissez le parcours qui vous correspond le mieux.",
                    style: theme.textTheme.bodyLarge?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),

            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final size = constraints.maxWidth;
                      final center = size / 2;
                      final radius = size / 2 * 0.9;

                      // Helper to position widgets
                      Widget positionImage(
                          double angleDeg, String assetPath, AppCategory category) {
                        // Angle in degrees from 3 o'clock
                        final angleRad = angleDeg * pi / 180;
                        // Distance from center (e.g. 60% of radius)
                        final dist = radius * 0.6;

                        final dx = center + dist * cos(angleRad);
                        final dy = center + dist * sin(angleRad);

                        final isSelected = _selectedCategory == category;

                        return Positioned(
                          left: dx - 40, // 40 is half of image size (80)
                          top: dy - 40,
                          child: IgnorePointer(
                            child: AnimatedScale(
                              scale: isSelected ? 1.2 : 1.0,
                              duration: const Duration(milliseconds: 300),
                              child: Image.asset(
                                assetPath,
                                width: 80,
                                height: 80,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        );
                      }

                      return GestureDetector(
                        onTapUp: (details) {
                          _handleTap(details, constraints.maxWidth);
                        },
                        child: Stack(
                          children: [
                            CustomPaint(
                              size: Size(constraints.maxWidth, constraints.maxWidth),
                              painter: CategoryWheelPainter(
                                selectedCategory: _selectedCategory,
                                animationValue: _controller.value,
                              ),
                            ),
                            // Future Maman: Top (-90°)
                            positionImage(-90, AppCategory.futureMaman.assetPath,
                                AppCategory.futureMaman),
                            // Nouvelle Maman: Bottom Right (30°)
                            positionImage(30, AppCategory.nouvelleMaman.assetPath,
                                AppCategory.nouvelleMaman),
                            // Serenite: Bottom Left (150°)
                            positionImage(
                                150,
                                AppCategory.sereniteQuotidienne.assetPath,
                                AppCategory.sereniteQuotidienne),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            // Selected Category Description
            SizedBox(
              height: 160,
              child: AnimatedOpacity(
                opacity: _selectedCategory != null ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 300),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _selectedCategory?.localizedName(context) ?? "",
                        style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSurface,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _selectedCategory?.localizedDescription(context) ?? "",
                        style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                              height: 1.5,
                            ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Continue Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed:
                      _selectedCategory != null && !_isLoading ? _onContinue : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          "Confirmer",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleTap(TapUpDetails details, double size) {
    final center = Offset(size / 2, size / 2);
    final touchPoint = details.localPosition;
    final dy = touchPoint.dy - center.dy;
    final dx = touchPoint.dx - center.dx;

    // Calculate angle in radians from positive X axis (Right)
    // Range: -pi to pi
    double angle = atan2(dy, dx);

    // Convert to degrees: -180 to 180
    double deg = angle * 180 / pi;

    // Normalize to 0-360 (counter-clockwise notation usually, but here atan2 is:
    // 0 = Right, 90 = Bottom, 180 = Left, -90 = Top)
    // Let's normalize to standard 0-360 clockwise from Right (since Y is down)
    if (deg < 0) {
      deg += 360;
    }

    // Now:
    // 0° = Right
    // 90° = Bottom
    // 180° = Left
    // 270° = Top

    AppCategory selected;

    // Define Segments matching the Painter

    // Nouvelle Maman: Right Segment
    // Painter: -30° (-pi/6) to 90° (pi/2)
    // -30° corresponds to 330°
    // Range: [330, 360] U [0, 90]
    if (deg >= 330 || deg < 90) {
      selected = AppCategory.nouvelleMaman;
    }
    // Serenite: Bottom-Left Segment
    // Painter: 90° (pi/2) to 210° (7pi/6)
    // Range: [90, 210]
    else if (deg >= 90 && deg < 210) {
      selected = AppCategory.sereniteQuotidienne;
    }
    // Future Maman: Top-Left Segment
    // Painter: -150° (-5pi/6) to -30° (-pi/6)
    // -150° corresponds to 210°
    // -30° corresponds to 330°
    // Range: [210, 330]
    else {
      selected = AppCategory.futureMaman;
    }

    _onCategorySelected(selected);
  }
}

class CategoryWheelPainter extends CustomPainter {
  final AppCategory? selectedCategory;
  final double animationValue;

  CategoryWheelPainter({
    required this.selectedCategory,
    required this.animationValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2 * 0.9;

    // Draw 3 segments
    // Future Maman: Top (300° to 60°)
    // Nouvelle Maman: Right (60° to 180°)
    // Serenite: Left (180° to 300°)

    // Angles in radians (starting from 3 o'clock = 0)
    // Top is -90° (-pi/2)

    // Future Maman: -90 - 60 = -150° to -90 + 60 = -30°
    // Rad: -5pi/6 to -pi/6
    _drawSegment(
      canvas,
      center,
      radius,
      -5 * pi / 6,
      2 * pi / 3,
      AppCategory.futureMaman,
    );

    // Nouvelle Maman: -30° to 90°
    // Rad: -pi/6 to pi/2
    _drawSegment(
      canvas,
      center,
      radius,
      -pi / 6,
      2 * pi / 3,
      AppCategory.nouvelleMaman,
    );

    // Serenite: 90° to 210°
    // Rad: pi/2 to 7pi/6
    _drawSegment(
      canvas,
      center,
      radius,
      pi / 2,
      2 * pi / 3,
      AppCategory.sereniteQuotidienne,
    );
  }

  void _drawSegment(Canvas canvas, Offset center, double radius,
      double startAngle, double sweepAngle, AppCategory category) {
    final isSelected = selectedCategory == category;
    final paint = Paint()
      ..style = PaintingStyle.fill
      ..color = category.color;

    if (isSelected) {
      // Highlight effect
      paint.color = Color.lerp(category.color, Colors.white, 0.3)!;
    }

    // Draw arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      true,
      paint,
    );

    // Draw border
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.white
      ..strokeWidth = 4;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      true,
      borderPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CategoryWheelPainter oldDelegate) {
    return oldDelegate.selectedCategory != selectedCategory ||
        oldDelegate.animationValue != animationValue;
  }
}

import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import '../services/notification_service.dart';

/// Shown once after onboarding category selection, before home. Explains
/// reminders and is the first place we request notification permission —
/// not on cold launch ([NotificationService.initialize] keeps Darwin
/// `request*Permission` flags false so the OS dialog does not appear
/// during plugin setup).
class NotificationPrimerScreen extends StatelessWidget {
  const NotificationPrimerScreen({super.key});

  Future<void> _onEnable(BuildContext context) async {
    await NotificationService.requestPermissions();
    var canExact = await NotificationService.canScheduleExactAlarms();
    if (!canExact) {
      await NotificationService.requestExactAlarmPermission();
    }
    await NotificationService.scheduleAllRecurringNotifications();
    await NotificationService.debugPrintPendingNotifications();
    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              Text(
                l10n.notifPrimerTitle,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF2D3436),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: Text(
                    l10n.notifPrimerBody,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: const Color(0xFF636E72),
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: () => _onEnable(context),
                  child: Text(l10n.notifPrimerEnable),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.notifPrimerLater),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

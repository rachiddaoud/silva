import 'package:flutter/material.dart';
import '../models/day_entry.dart';
import '../models/emotion.dart';
import '../services/preferences_service.dart';
import '../utils/chart_data_utils.dart';
import '../widgets/charts/victory_bar_chart.dart';
import '../widgets/charts/emotion_line_chart.dart';
import '../widgets/charts/mood_distribution.dart';
import '../widgets/charts/top_victories_list.dart';
import '../widgets/charts/weekday_pattern.dart';
import '../l10n/app_localizations.dart';

enum ChartPeriod { weekly, monthly }

class ChartsScreen extends StatefulWidget {
  const ChartsScreen({super.key});

  @override
  State<ChartsScreen> createState() => _ChartsScreenState();
}

class _ChartsScreenState extends State<ChartsScreen> {
  ChartPeriod _selectedPeriod = ChartPeriod.weekly;
  List<DayEntry> _history = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
    });

    final history = await PreferencesService.getHistory();
    history.sort((a, b) => b.date.compareTo(a.date));

    if (mounted) {
      setState(() {
        _history = history;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isWeekly = _selectedPeriod == ChartPeriod.weekly;
    final days = isWeekly ? 7 : 30;

    final summary = ChartDataUtils.buildSummary(_history, days);
    final victoryData = ChartDataUtils.getVictoryDataForPeriod(_history, days);
    final emotionData = ChartDataUtils.getEmotionDataForPeriod(_history, days);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          l10n.statistics,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close, color: theme.colorScheme.onSurface),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                color: theme.colorScheme.primary,
              ),
            )
          : _history.isEmpty
              ? _EmptyState(l10n: l10n, theme: theme)
              : RefreshIndicator(
                  onRefresh: _loadHistory,
                  color: theme.colorScheme.primary,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _PeriodToggle(
                          isWeekly: isWeekly,
                          onChanged: (weekly) {
                            setState(() {
                              _selectedPeriod = weekly
                                  ? ChartPeriod.weekly
                                  : ChartPeriod.monthly;
                            });
                          },
                        ),
                        const SizedBox(height: 20),
                        _OverviewHero(summary: summary),
                        const SizedBox(height: 16),
                        _StatGrid(summary: summary),
                        const SizedBox(height: 20),
                        _SectionCard(
                          title: l10n.victoriesChart,
                          icon: Icons.star_rounded,
                          iconColor: theme.colorScheme.secondary,
                          child: VictoryBarChart(
                            victoryData: victoryData,
                            isWeekly: isWeekly,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _SectionCard(
                          title: l10n.moodTrend,
                          icon: Icons.favorite_rounded,
                          iconColor: theme.colorScheme.primary,
                          child: EmotionLineChart(
                            emotionData: emotionData,
                            isWeekly: isWeekly,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _SectionCard(
                          title: l10n.statsMoodDistribution,
                          icon: Icons.sentiment_satisfied_rounded,
                          iconColor: theme.colorScheme.primary,
                          child: MoodDistribution(
                            moodCounts: summary.moodCounts,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _SectionCard(
                          title: l10n.statsTopVictories,
                          icon: Icons.emoji_events_rounded,
                          iconColor: const Color(0xFFFFB84D),
                          child: TopVictoriesList(
                            victories: summary.topVictories,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _SectionCard(
                          title: l10n.statsWeekdayPattern,
                          icon: Icons.calendar_view_week_rounded,
                          iconColor: theme.colorScheme.secondary,
                          child: WeekdayPattern(
                            averages: summary.weekdayAverages,
                            bestWeekday: summary.bestWeekday,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final AppLocalizations l10n;
  final ThemeData theme;

  const _EmptyState({required this.l10n, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.insert_chart_outlined_rounded,
                size: 48,
                color: theme.colorScheme.primary.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              l10n.noDataYet,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.startAddingVictories,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.4,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodToggle extends StatelessWidget {
  final bool isWeekly;
  final ValueChanged<bool> onChanged;

  const _PeriodToggle({required this.isWeekly, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Center(
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ToggleButton(
              label: l10n.statsPeriod7,
              selected: isWeekly,
              onTap: () => onChanged(true),
            ),
            _ToggleButton(
              label: l10n.statsPeriod30,
              selected: !isWeekly,
              onTap: () => onChanged(false),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToggleButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ToggleButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? theme.colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: theme.colorScheme.primary.withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? theme.colorScheme.onPrimary
                : theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
      ),
    );
  }
}

/// Top banner combining a circular progress ring with the active-days
/// headline. Designed to set the emotional tone of the screen ("look how much
/// you tracked") before diving into raw numbers.
class _OverviewHero extends StatelessWidget {
  final StatsSummary summary;

  const _OverviewHero({required this.summary});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final percent = (summary.completionRate * 100).round();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary.withValues(alpha: 0.12),
            theme.colorScheme.secondary.withValues(alpha: 0.1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          _ProgressRing(
            value: summary.completionRate,
            color: theme.colorScheme.primary,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$percent%',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.statsOverview,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.statsActiveDaysValue(
                    summary.activeDays,
                    summary.daysInPeriod,
                  ),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.statsActiveDays.toLowerCase(),
                  style: TextStyle(
                    fontSize: 13,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  final double value;
  final Color color;
  final Widget child;

  const _ProgressRing({
    required this.value,
    required this.color,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      height: 72,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: 1,
              strokeWidth: 6,
              valueColor: AlwaysStoppedAnimation<Color>(
                color.withValues(alpha: 0.15),
              ),
            ),
          ),
          SizedBox.expand(
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
              builder: (context, v, _) => CircularProgressIndicator(
                value: v,
                strokeWidth: 6,
                strokeCap: StrokeCap.round,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _StatGrid extends StatelessWidget {
  final StatsSummary summary;

  const _StatGrid({required this.summary});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    final avgPerDayDisplay = summary.activeDays == 0
        ? '—'
        : summary.averagePerActiveDay
            .toStringAsFixed(summary.averagePerActiveDay >= 10 ? 0 : 1);

    final bestDayDisplay =
        summary.bestDayCount > 0 ? summary.bestDayCount.toString() : '—';

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: Icons.star_rounded,
                iconColor: theme.colorScheme.secondary,
                label: l10n.statsTotalVictories,
                value: summary.totalVictories.toString(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatTile(
                icon: Icons.trending_up_rounded,
                iconColor: theme.colorScheme.primary,
                label: l10n.statsAvgPerDay,
                value: avgPerDayDisplay,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: Icons.emoji_events_rounded,
                iconColor: const Color(0xFFFFB84D),
                label: l10n.statsBestDay,
                value: bestDayDisplay,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MoodStatTile(
                emotion: summary.averageMoodEmotion,
                label: l10n.statsAverageMood,
                emptyLabel: l10n.statsNoMood,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  const _StatTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              height: 1.1,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _MoodStatTile extends StatelessWidget {
  final Emotion? emotion;
  final String label;
  final String emptyLabel;

  const _MoodStatTile({
    required this.emotion,
    required this.label,
    required this.emptyLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = emotion?.moodColor ?? theme.colorScheme.onSurface;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: emotion != null
                ? Image.asset(
                    emotion!.imagePath,
                    width: 20,
                    height: 20,
                    fit: BoxFit.contain,
                  )
                : Icon(
                    Icons.sentiment_neutral_rounded,
                    size: 20,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.35),
                  ),
          ),
          const SizedBox(height: 10),
          Text(
            emotion?.description ?? emptyLabel,
            style: TextStyle(
              fontSize: emotion != null ? 14 : 13,
              fontWeight: FontWeight.w700,
              height: 1.2,
              color: emotion != null
                  ? theme.colorScheme.onSurface
                  : theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconColor;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 16, color: iconColor),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }
}

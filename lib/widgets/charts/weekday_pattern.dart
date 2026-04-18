import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../l10n/app_localizations.dart';

/// Seven vertical bars showing the average number of victories per weekday
/// over the selected period. The best weekday is highlighted with the
/// secondary accent; the others use a subtle tint.
class WeekdayPattern extends StatelessWidget {
  final List<double> averages;
  final int bestWeekday;

  const WeekdayPattern({
    super.key,
    required this.averages,
    required this.bestWeekday,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();

    final maxValue = averages.fold<double>(
      0,
      (acc, v) => v > acc ? v : acc,
    );

    // DateTime(2024, 1, 1) is a Monday, which aligns with weekday index 0.
    final weekdayLabels = List<String>.generate(7, (i) {
      final date = DateTime(2024, 1, 1 + i);
      return DateFormat.E(locale).format(date);
    });

    final bestDayLabel = maxValue > 0
        ? DateFormat.EEEE(locale).format(DateTime(2024, 1, 1 + bestWeekday))
        : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 130,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (int i = 0; i < 7; i++)
                  Expanded(
                    child: _WeekdayBar(
                      label: weekdayLabels[i],
                      value: averages[i],
                      maxValue: maxValue,
                      isBest: i == bestWeekday && maxValue > 0,
                    ),
                  ),
              ],
            ),
          ),
          if (bestDayLabel != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.secondary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.trending_up_rounded,
                    size: 16,
                    color: theme.colorScheme.secondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.statsMostProductive(
                        _capitalize(bestDayLabel),
                      ),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }
}

class _WeekdayBar extends StatelessWidget {
  final String label;
  final double value;
  final double maxValue;
  final bool isBest;

  const _WeekdayBar({
    required this.label,
    required this.value,
    required this.maxValue,
    required this.isBest,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fraction = maxValue == 0 ? 0.0 : (value / maxValue).clamp(0.0, 1.0);
    const minBarHeight = 6.0;
    const maxBarHeight = 90.0;
    final desiredBarHeight =
        minBarHeight + (maxBarHeight - minBarHeight) * fraction;

    final baseColor = isBest
        ? theme.colorScheme.secondary
        : theme.colorScheme.primary.withValues(alpha: 0.55);

    // Fixed-height parent (130): intrinsic label + bar + label can overflow by a
    // few pixels on some devices/fonts. Give the bar the remaining space and
    // clamp its height so the Column never overflows.
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      mainAxisSize: MainAxisSize.max,
      children: [
        Text(
          value > 0 ? value.toStringAsFixed(value >= 10 ? 0 : 1) : '·',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface
                .withValues(alpha: value > 0 ? 0.7 : 0.3),
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final h = desiredBarHeight.clamp(
                minBarHeight,
                constraints.maxHeight,
              );
              return Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: 14,
                  height: h,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        baseColor,
                        baseColor.withValues(alpha: 0.7),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6),
                      bottom: Radius.circular(3),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label.substring(0, label.length > 3 ? 3 : label.length),
          style: TextStyle(
            fontSize: 11,
            fontWeight: isBest ? FontWeight.w700 : FontWeight.w500,
            color: isBest
                ? theme.colorScheme.secondary
                : theme.colorScheme.onSurface.withValues(alpha: 0.55),
          ),
        ),
      ],
    );
  }
}

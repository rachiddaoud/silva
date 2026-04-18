import 'package:flutter/material.dart';
import '../../utils/chart_data_utils.dart';
import '../../l10n/app_localizations.dart';

/// A ranked list of the most completed victories in the period.
/// Shows up to [maxItems] entries (default 3) with a progress bar scaled
/// against the top entry for visual comparison.
class TopVictoriesList extends StatelessWidget {
  final List<TopVictory> victories;
  final int maxItems;

  const TopVictoriesList({
    super.key,
    required this.victories,
    this.maxItems = 3,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    if (victories.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Text(
          l10n.statsNoVictoriesLogged,
          style: TextStyle(
            fontSize: 13,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
          ),
        ),
      );
    }

    final items = victories.take(maxItems).toList();
    final topCount = items.first.count;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            _VictoryRow(
              rank: i + 1,
              entry: items[i],
              topCount: topCount,
            ),
            if (i != items.length - 1) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _VictoryRow extends StatelessWidget {
  final int rank;
  final TopVictory entry;
  final int topCount;

  const _VictoryRow({
    required this.rank,
    required this.entry,
    required this.topCount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final fraction = topCount == 0 ? 0.0 : (entry.count / topCount).clamp(0.0, 1.0);

    // Soft accent colors for the top 3 ranks.
    final rankColors = [
      const Color(0xFFFFB84D), // gold
      const Color(0xFFBFC7CF), // silver
      const Color(0xFFD4946A), // bronze
    ];
    final accent = rank <= rankColors.length
        ? rankColors[rank - 1]
        : theme.colorScheme.primary;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.18),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            '$rank',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Image.asset(
              entry.card.imagePath,
              fit: BoxFit.contain,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                entry.card.text,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: Stack(
                        children: [
                          Container(
                            height: 6,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.06),
                          ),
                          FractionallySizedBox(
                            widthFactor: fraction,
                            child: Container(
                              height: 6,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    theme.colorScheme.secondary
                                        .withValues(alpha: 0.95),
                                    theme.colorScheme.secondary
                                        .withValues(alpha: 0.6),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    l10n.statsTimesCompleted(entry.count),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

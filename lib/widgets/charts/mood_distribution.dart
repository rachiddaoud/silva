import 'package:flutter/material.dart';
import '../../models/emotion.dart';
import '../../l10n/app_localizations.dart';

/// Horizontal bar chart showing how often each emotion was recorded in the
/// period. Empty emotions are hidden to keep the card compact and readable.
class MoodDistribution extends StatelessWidget {
  final Map<Emotion, int> moodCounts;

  const MoodDistribution({super.key, required this.moodCounts});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    if (moodCounts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Text(
          l10n.statsNoMoodLogged,
          style: TextStyle(
            fontSize: 13,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
          ),
        ),
      );
    }

    // Preserve the natural order of Emotion.emotions so the bars always appear
    // in the same visual sequence regardless of recording order.
    final entries = Emotion.emotions
        .where((e) => (moodCounts[e] ?? 0) > 0)
        .map((e) => MapEntry(e, moodCounts[e]!))
        .toList();

    final maxCount = entries.fold<int>(
      0,
      (acc, entry) => entry.value > acc ? entry.value : acc,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < entries.length; i++) ...[
            _MoodBar(
              emotion: entries[i].key,
              count: entries[i].value,
              maxCount: maxCount,
            ),
            if (i != entries.length - 1) const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _MoodBar extends StatelessWidget {
  final Emotion emotion;
  final int count;
  final int maxCount;

  const _MoodBar({
    required this.emotion,
    required this.count,
    required this.maxCount,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fraction = maxCount == 0 ? 0.0 : (count / maxCount).clamp(0.0, 1.0);

    return Row(
      children: [
        Image.asset(
          emotion.imagePath,
          width: 24,
          height: 24,
          fit: BoxFit.contain,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      emotion.description,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.8),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    count.toString(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Stack(
                  children: [
                    Container(
                      height: 8,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
                    ),
                    FractionallySizedBox(
                      widthFactor: fraction,
                      child: Container(
                        height: 8,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              emotion.moodColor.withValues(alpha: 0.95),
                              emotion.moodColor.withValues(alpha: 0.7),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../pregnancy_models.dart';

/// Success-state card: care level, summary, guidance, doctor questions, and the
/// required disclaimer. Purely presentational — takes a [PregnancyGuidance].
class GuidanceResultCard extends StatelessWidget {
  const GuidanceResultCard({super.key, required this.guidance});

  final PregnancyGuidance guidance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (color, icon) = _careLevelStyle(guidance.careLevel);

    return Card(
      elevation: 0,
      color: color.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Care level chip
            Row(
              children: [
                Icon(icon, color: color),
                const SizedBox(width: 8),
                Text(
                  'Care level: ${guidance.careLevel.label}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (guidance.summary.isNotEmpty) ...[
              Text(guidance.summary, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 12),
            ],

            Text(guidance.guidance, style: theme.textTheme.bodyMedium),

            if (guidance.doctorQuestions.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                'Questions to ask your doctor',
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ...guidance.doctorQuestions.map(
                (q) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('•  '),
                      Expanded(
                          child: Text(q, style: theme.textTheme.bodyMedium)),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 20),
            const Divider(height: 1),
            const SizedBox(height: 12),
            // Required, always-present disclaimer.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline,
                    size: 18, color: theme.colorScheme.outline),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    guidance.disclaimer,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.outline,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  (Color, IconData) _careLevelStyle(CareLevel level) {
    switch (level) {
      case CareLevel.contactDoctor:
        return (Colors.red.shade700, Icons.priority_high);
      case CareLevel.monitor:
        return (Colors.orange.shade800, Icons.visibility_outlined);
      case CareLevel.routine:
        return (Colors.green.shade700, Icons.check_circle_outline);
    }
  }
}

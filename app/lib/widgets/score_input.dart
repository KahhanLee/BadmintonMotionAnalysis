import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';
import 'package:shuttlesense/domain/match_score.dart';

/// Validates the optional "Final score" row (plan §2.3, §3.7).
/// Both empty is fine (no score); otherwise both are needed and must form a
/// valid one-game-to-21 result. Returns an error message or null.
String? validateScoreFields(String player, String opponent) {
  final a = player.trim();
  final b = opponent.trim();
  if (a.isEmpty && b.isEmpty) return null;
  if (a.isEmpty || b.isEmpty) return 'Enter both scores, or leave both empty.';
  final pa = int.tryParse(a);
  final pb = int.tryParse(b);
  if (pa == null || pb == null) return 'Scores must be whole numbers.';
  return validateGameScore(pa, pb)?.message;
}

/// The score, or null when the fields are empty or invalid.
MatchScore? parseScoreFields(String player, String opponent) {
  if (validateScoreFields(player, opponent) != null) return null;
  final pa = int.tryParse(player.trim());
  final pb = int.tryParse(opponent.trim());
  if (pa == null || pb == null) return null;
  return MatchScore(player: pa, opponent: pb);
}

/// "Final score  You [21] – [17] Opp" row with inline validation.
class ScoreInput extends StatelessWidget {
  const ScoreInput({
    required this.player,
    required this.opponent,
    required this.error,
    required this.onChanged,
    super.key,
  });

  final TextEditingController player;
  final TextEditingController opponent;
  final String? error;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Final score (optional)',
                style: theme.textTheme.labelSmall?.copyWith(color: muted),
              ),
            ),
            Text('You', style: theme.textTheme.bodySmall),
            const SizedBox(width: AppSpacing.gutterXs),
            _ScoreBox(
              controller: player,
              label: 'Your score',
              onChanged: onChanged,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text('–', style: context.monoStyles.medium),
            ),
            _ScoreBox(
              controller: opponent,
              label: 'Opponent score',
              onChanged: onChanged,
            ),
            const SizedBox(width: AppSpacing.gutterXs),
            Text('Opp', style: theme.textTheme.bodySmall),
          ],
        ),
        if (error case final error?)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.gutterXs),
            child: Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }
}

class _ScoreBox extends StatelessWidget {
  const _ScoreBox({
    required this.controller,
    required this.label,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 48,
      child: Semantics(
        label: label,
        child: TextField(
          controller: controller,
          onChanged: (_) => onChanged(),
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(2),
          ],
          style: context.monoStyles.medium,
          decoration: InputDecoration(
            isDense: true,
            hintText: '0',
            filled: true,
            fillColor: scheme.surfaceContainerLow,
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
            border: _border(scheme.outlineVariant),
            enabledBorder: _border(scheme.outlineVariant),
            focusedBorder: _border(scheme.primary),
          ),
        ),
      ),
    );
  }

  static OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.base),
    borderSide: BorderSide(color: color),
  );
}

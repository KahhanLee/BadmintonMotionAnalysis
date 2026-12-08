import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';
import 'package:shuttlesense/data/fixtures/fixture_sessions.dart';
import 'package:shuttlesense/data/providers.dart';
import 'package:shuttlesense/domain/session.dart';
import 'package:shuttlesense/domain/upload_rules.dart';
import 'package:shuttlesense/widgets/labeled_field.dart';
import 'package:shuttlesense/widgets/pills.dart';
import 'package:shuttlesense/widgets/score_input.dart';

/// "Save Recorded Session" sheet (plan F7). Pops with the saved session id.
class SaveSessionSheet extends ConsumerStatefulWidget {
  const SaveSessionSheet({
    required this.duration,
    required this.isDemo,
    super.key,
  });

  final Duration duration;

  /// Demo recordings borrow sample strokes so the report isn't empty.
  final bool isDemo;

  @override
  ConsumerState<SaveSessionSheet> createState() => _SaveSessionSheetState();
}

class _SaveSessionSheetState extends ConsumerState<SaveSessionSheet> {
  final _name = TextEditingController(text: 'Live Session');
  final _you = TextEditingController();
  final _opp = TextEditingController();
  MatchType _type = MatchType.singles;
  String? _scoreError;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _you, _opp]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final scoreError = _type == MatchType.drill
        ? null
        : validateScoreFields(_you.text, _opp.text);
    setState(() => _scoreError = scoreError);
    if (scoreError != null || _saving) return;
    setState(() => _saving = true);

    final now = DateTime.now();
    final name = _name.text.trim().isEmpty ? 'Live Session' : _name.text.trim();
    final sample = FixtureSessions.singlesFootwork.strokes;
    final session = Session(
      id: 'live-${now.microsecondsSinceEpoch}',
      name: name,
      source: SessionSource.live,
      matchType: _type,
      fps: 30,
      duration: widget.duration,
      recordedAt: now,
      score: _type == MatchType.drill
          ? null
          : parseScoreFields(_you.text, _opp.text),
      strokes: widget.isDemo
          ? sample.where((s) => s.impactAt <= widget.duration).toList()
          : const [],
    );
    try {
      await ref.read(sessionRepositoryProvider).saveSession(session);
      ref.invalidate(sessionsProvider);
      if (mounted) Navigator.of(context).pop(session.id);
    } on Exception {
      // Keep the sheet open so nothing typed is lost (review M8).
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Couldn't save the session. Try again."),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        0,
        AppSpacing.pageMargin,
        AppSpacing.gutterMd + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Save Recorded Session',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              Text(
                formatTimestamp(widget.duration),
                style: context.monoStyles.small.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.gutterSm),
          LabeledField(label: 'Session name', controller: _name),
          const SizedBox(height: AppSpacing.gutterSm),
          PillChoice<MatchType>(
            options: MatchType.values,
            selected: _type,
            labelOf: (t) => t.label,
            onChanged: (t) => setState(() {
              _type = t;
              _scoreError = null;
            }),
          ),
          if (_type != MatchType.drill) ...[
            const SizedBox(height: AppSpacing.gutterSm),
            ScoreInput(
              player: _you,
              opponent: _opp,
              error: _scoreError,
              onChanged: () {
                if (_scoreError != null) setState(() => _scoreError = null);
              },
            ),
          ],
          const SizedBox(height: AppSpacing.gutterMd),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save & View Report'),
          ),
        ],
      ),
    );
  }
}

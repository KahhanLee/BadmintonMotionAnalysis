import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shuttlesense/core/feature_flags.dart';
import 'package:shuttlesense/core/router/app_tab.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';
import 'package:shuttlesense/domain/session.dart';
import 'package:shuttlesense/domain/upload_rules.dart';
import 'package:shuttlesense/features/upload/calibration_card.dart';
import 'package:shuttlesense/features/upload/sample_clips.dart';
import 'package:shuttlesense/widgets/cards.dart';
import 'package:shuttlesense/widgets/labeled_field.dart';
import 'package:shuttlesense/widgets/page_scaffold.dart';
import 'package:shuttlesense/widgets/pills.dart';
import 'package:shuttlesense/widgets/score_input.dart';
import 'package:shuttlesense/widgets/screen_header.dart';

/// Stitch `video_upload_calibration`, MVP version: clips up to 3 minutes
/// (plan §0.2, F8).
class UploadScreen extends ConsumerStatefulWidget {
  const UploadScreen({super.key});

  @override
  ConsumerState<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends ConsumerState<UploadScreen> {
  final _name = TextEditingController(text: 'Evening Club Sparring — Court 3');
  final _you = TextEditingController();
  final _opp = TextEditingController();
  MatchType _type = MatchType.singles;
  PickedClip? _clip;
  String? _scoreError;

  @override
  void dispose() {
    for (final c in [_name, _you, _opp]) {
      c.dispose();
    }
    super.dispose();
  }

  UploadCheck? get _check => switch (_clip) {
    final clip? => checkClip(length: clip.length, fps: clip.fps),
    null => null,
  };

  Future<void> _pick() async {
    final clip = await showModalBottomSheet<PickedClip>(
      context: context,
      showDragHandle: true,
      builder: (_) => const _SampleClipPicker(),
    );
    if (clip != null) setState(() => _clip = clip);
  }

  void _analyze() {
    final clip = _clip;
    if (clip == null || _check is! UploadOk) return;
    final error = _type == MatchType.drill
        ? null
        : validateScoreFields(_you.text, _opp.text);
    setState(() => _scoreError = error);
    if (error != null) return;
    context.go(AppRoutes.processing(jobIdFor(clip)));
  }

  @override
  Widget build(BuildContext context) {
    final check = _check;
    return PageScaffold(
      header: const ScreenHeader(
        title: 'Upload & Calibrate',
        subtitle: 'Clips up to 3 min · filmed from behind the baseline',
        actions: [TagPill('Cloud'), SizedBox(width: 8), SettingsAvatarButton()],
      ),
      bottom: FilledButton.icon(
        onPressed: check is UploadOk ? _analyze : null,
        icon: const Icon(Symbols.auto_awesome),
        label: Text(switch (_clip) {
          final clip? => 'Analyze Clip (Est. ${estimateSeconds(clip.length)}s)',
          null => 'Pick a clip to analyze',
        }),
      ),
      children: [
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LabeledField(label: 'Session name', controller: _name),
              const SizedBox(height: AppSpacing.gutterSm),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Match type',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                  PillChoice<MatchType>(
                    options: MatchType.values,
                    selected: _type,
                    labelOf: (t) => t.label,
                    onChanged: (t) => setState(() => _type = t),
                  ),
                ],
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
            ],
          ),
        ),
        _ClipCard(clip: _clip, check: check, onPick: _pick),
        CalibrationCard(doubles: _type == MatchType.doubles),
      ],
    );
  }
}

/// Rough processing estimate shown on the button: ~1 minute for a 3-minute
/// clip (plan §15 KPI), at least 10 s.
int estimateSeconds(Duration clipLength) =>
    (clipLength.inSeconds / 3).round().clamp(10, 600);

class _ClipCard extends StatelessWidget {
  const _ClipCard({
    required this.clip,
    required this.check,
    required this.onPick,
  });

  final PickedClip? clip;
  final UploadCheck? check;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = clip;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (c == null)
            Text(
              'No video selected yet.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.fileName,
                        style: theme.textTheme.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${formatClock(c.length)} · ${c.fps} FPS',
                        style: context.monoStyles.small.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (check is UploadOk)
                  const TagPill('Clip', icon: Symbols.check_circle),
              ],
            ),
          if (check case UploadTooLong(:final message))
            _Note(message, color: scheme.error),
          if (check case UploadEmpty(:final message))
            _Note(message, color: scheme.error),
          if (FeatureFlags.showShuttleSpeed)
            if (check case UploadOk(lowFpsHint: true))
              _Note(
                'Shuttle speed needs 120+ FPS.',
                color: context.extraColors.warning,
              ),
          const SizedBox(height: AppSpacing.gutterSm),
          OutlinedButton.icon(
            onPressed: onPick,
            icon: const Icon(Symbols.video_library),
            label: Text(c == null ? 'Choose video' : 'Choose another video'),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.gutterSm),
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
    ),
  );
}

class _SampleClipPicker extends StatelessWidget {
  const _SampleClipPicker();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.pageMargin,
            ),
            child: Text(
              'Sample clips (the real file picker arrives in phase S6)',
              style: theme.textTheme.labelSmall,
            ),
          ),
          for (final clip in sampleClips)
            ListTile(
              leading: const Icon(Symbols.movie),
              title: Text(clip.fileName),
              subtitle: Text('${formatClock(clip.length)} · ${clip.fps} FPS'),
              onTap: () => Navigator.of(context).pop(clip),
            ),
        ],
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shuttlesense/core/router/app_tab.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';
import 'package:shuttlesense/data/fixtures/fixture_pose.dart';
import 'package:shuttlesense/data/providers.dart';
import 'package:shuttlesense/domain/player_profile.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/domain/pose_metrics.dart';
import 'package:shuttlesense/domain/upload_rules.dart';
import 'package:shuttlesense/features/auth/auth_controller.dart';
import 'package:shuttlesense/features/live/live_viewfinder.dart';
import 'package:shuttlesense/features/live/save_session_sheet.dart';
import 'package:shuttlesense/services/pose/live_pose_source.dart';
import 'package:shuttlesense/widgets/cards.dart';
import 'package:shuttlesense/widgets/page_scaffold.dart';
import 'package:shuttlesense/widgets/pills.dart';

/// Stitch `live_camera_analysis` (plan F3–F7).
///
/// Where a live pose source exists (Android/iOS via ML Kit) it shows the
/// camera with the real skeleton, FPS and framing. Elsewhere (web until S2)
/// it runs in demo mode with the mock-up pose and sample numbers, clearly
/// marked DEMO. Stroke labels (S4) and swing speed (S3) aren't live yet.
class LiveScreen extends ConsumerStatefulWidget {
  const LiveScreen({super.key});

  @override
  ConsumerState<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends ConsumerState<LiveScreen> {
  final _fps = FpsMeter();
  StreamSubscription<PoseFrame>? _sub;
  PoseFrame? _frame;
  String? _error;
  bool _front = false;
  bool _recording = false;
  Duration _elapsed = Duration.zero;
  Timer? _timer;

  LivePoseSource get _source => ref.read(livePoseSourceProvider);
  bool get _demo => !_source.isSupported;

  @override
  void initState() {
    super.initState();
    if (_demo) {
      _frame = fixtureSmashPose();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _startCamera());
    }
  }

  Future<void> _startCamera() async {
    await _sub?.cancel();
    _fps.reset();
    try {
      await _source.start(useFrontCamera: _front);
      _sub = _source.frames.listen((frame) {
        _fps.add(frame.timestamp);
        if (mounted) setState(() => _frame = frame);
      });
      if (mounted) setState(() => _error = null);
    } on PoseSourceException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _toggleRecording() {
    if (_recording) {
      _timer?.cancel();
      setState(() => _recording = false);
      unawaited(_openSaveSheet());
      return;
    }
    setState(() {
      _recording = true;
      _elapsed = Duration.zero;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsed += const Duration(seconds: 1));
    });
  }

  Future<void> _openSaveSheet() async {
    final savedId = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => SaveSessionSheet(duration: _elapsed, isDemo: _demo),
    );
    if (savedId != null && mounted) {
      context.go(AppRoutes.sessionReport(savedId));
    }
  }

  void _notYet(String what) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$what arrives in phase S3.')));
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_sub?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Keep the provider (and the camera) alive while this screen is shown.
    ref.watch(livePoseSourceProvider);
    final profile = ref.watch(authControllerProvider);
    final rightHanded = profile?.handedness != Handedness.left;
    final calibrated = profile?.heightCm != null;
    final fpsText = _demo ? 'DEMO' : '${_fps.fps.round()} FPS';
    return PageScaffold(
      header: _LiveHeader(
        fpsText: fpsText,
        rightHanded: rightHanded,
        onToggleHand: () => ref
            .read(authControllerProvider.notifier)
            .updateProfile(
              (p) => p.copyWith(
                handedness: rightHanded ? Handedness.left : Handedness.right,
              ),
            ),
      ),
      children: [
        LiveViewfinder(
          preview: _demo ? null : _source.buildPreview(),
          frame: _frame,
          rightHanded: rightHanded,
          calibrated: calibrated,
          message: _error,
          banner: StrokeBanner(
            label: _demo ? 'SMASH' : null,
            detail: _demo ? '94% conf' : null,
            trailing: _recording
                ? '${formatTimestamp(_elapsed)} · REC'
                : (_demo ? 'Demo pose' : 'Ready'),
          ),
        ),
        _SpeedCards(demo: _demo),
        _Controls(
          recording: _recording,
          elapsed: _elapsed,
          onRecord: _toggleRecording,
          onFlip: _demo
              ? null
              : () {
                  setState(() => _front = !_front);
                  unawaited(_startCamera());
                },
          onCalibrate: () => _notYet('Court-corner calibration'),
        ),
        if (_demo)
          Text(
            'Demo mode: live pose in the browser arrives in phase S2. On '
            'Android the camera and ML Kit skeleton run on-device.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

class _LiveHeader extends StatelessWidget {
  const _LiveHeader({
    required this.fpsText,
    required this.rightHanded,
    required this.onToggleHand,
  });

  final String fpsText;
  final bool rightHanded;
  final VoidCallback onToggleHand;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        AppSpacing.gutterMd,
        AppSpacing.pageMargin,
        AppSpacing.gutterSm,
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: scheme.primary,
            child: Icon(
              Symbols.sports_tennis,
              size: 18,
              color: scheme.onPrimary,
            ),
          ),
          const SizedBox(width: AppSpacing.gutterSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ShuttleSense', style: theme.textTheme.titleMedium),
                Text(
                  'LIVE · $fpsText',
                  style: context.monoStyles.small.copyWith(
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
          ),
          Pill(
            label: rightHanded ? 'Right' : 'Left',
            icon: Symbols.front_hand,
            selected: false,
            onTap: onToggleHand,
          ),
          IconButton(
            tooltip: 'Camera guide and settings',
            onPressed: () => context.push(AppRoutes.settings),
            icon: const Icon(Symbols.tune),
          ),
        ],
      ),
    );
  }
}

class _SpeedCards extends ConsumerWidget {
  const _SpeedCards({required this.demo});

  final bool demo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(speedUnitProvider);
    final scheme = Theme.of(context).colorScheme;
    return EqualHeightRow(
      children: [
        MetricTile(
          label: 'Swing speed',
          value: demo ? unit.format(142) : '—',
          unit: unit.label,
          caption: demo ? 'Wrist peak · demo value' : 'Arrives in phase S3',
          valueColor: scheme.primary,
          trailing: Icon(Symbols.speed, size: 18, color: scheme.primary),
        ),
        MetricTile(
          label: 'Shuttle speed',
          value: '—',
          unit: unit.label,
          caption: 'Upload 120+ FPS for shuttle speed',
          valueColor: scheme.secondary,
        ),
      ],
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.recording,
    required this.elapsed,
    required this.onRecord,
    required this.onFlip,
    required this.onCalibrate,
  });

  final bool recording;
  final Duration elapsed;
  final VoidCallback onRecord;
  final VoidCallback? onFlip;
  final VoidCallback onCalibrate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        RoundIconButton(
          tooltip: 'Flip camera',
          onPressed: onFlip,
          icon: Symbols.flip_camera_ios,
        ),
        const SizedBox(width: AppSpacing.gutterSm),
        Expanded(
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: recording ? scheme.secondary : scheme.primary,
              foregroundColor: recording
                  ? scheme.onSecondary
                  : scheme.onPrimary,
            ),
            onPressed: onRecord,
            icon: Icon(
              recording ? Symbols.stop_circle : Symbols.radio_button_checked,
              fill: 1,
            ),
            label: Text(
              recording
                  ? 'Stop & Save (${formatTimestamp(elapsed)})'
                  : 'Start Recording',
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.gutterSm),
        RoundIconButton(
          tooltip: 'Calibrate 4 court corners',
          onPressed: onCalibrate,
          icon: Symbols.crop_free,
        ),
      ],
    );
  }
}

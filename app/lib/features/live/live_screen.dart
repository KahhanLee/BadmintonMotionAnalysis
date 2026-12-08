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
import 'package:shuttlesense/features/live/live_pose_controller.dart';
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
  late final LivePoseSource _source = ref.read(livePoseSourceProvider);
  late final LivePoseController _camera = LivePoseController(_source)
    ..addListener(_onCameraChanged);
  late final AppLifecycleListener _lifecycle;
  final PoseFrame _demoFrame = fixtureSmashPose();

  /// The camera runs only while all three hold (review H1): the Live tab is
  /// the visible branch, the app is in the foreground, and no route (e.g.
  /// Settings) covers this screen.
  bool _tabVisible = false;
  bool _foreground = true;
  bool _covered = false;

  bool _recording = false;
  Duration _elapsed = Duration.zero;
  Timer? _timer;

  bool get _demo => !_source.isSupported;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onShow: () => _setForeground(true),
      onResume: () => _setForeground(true),
      onHide: () => _setForeground(false),
      onPause: () => _setForeground(false),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // go_router disables TickerMode for tab branches that aren't shown.
    _tabVisible = TickerMode.valuesOf(context).enabled;
    _syncCamera();
  }

  void _setForeground(bool value) {
    _foreground = value;
    _syncCamera();
  }

  void _syncCamera() =>
      _camera.setActive(_tabVisible && _foreground && !_covered);

  void _onCameraChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _openSettings() async {
    _covered = true;
    _syncCamera();
    await context.push(AppRoutes.settings);
    _covered = false;
    if (mounted) _syncCamera();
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
    _lifecycle.dispose();
    _camera
      ..removeListener(_onCameraChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Keep the provider (and the camera) alive while this screen exists.
    ref.watch(livePoseSourceProvider);
    final profile = ref.watch(authControllerProvider);
    final rightHanded = profile?.handedness != Handedness.left;
    final calibrated = profile?.heightCm != null;
    final fpsText = _demo ? 'DEMO' : '${_camera.fps.round()} FPS';
    return PageScaffold(
      header: _LiveHeader(
        fpsText: fpsText,
        rightHanded: rightHanded,
        onOpenSettings: _openSettings,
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
          preview: _demo || !_camera.isRunning ? null : _source.buildPreview(),
          frame: _demo ? _demoFrame : _camera.frame,
          rightHanded: rightHanded,
          calibrated: calibrated,
          message: _camera.error,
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
          onFlip: _demo ? null : () => unawaited(_camera.flip()),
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
    required this.onOpenSettings,
  });

  final String fpsText;
  final bool rightHanded;
  final VoidCallback onToggleHand;
  final VoidCallback onOpenSettings;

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
            onPressed: onOpenSettings,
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

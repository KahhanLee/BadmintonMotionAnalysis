import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shuttlesense/core/router/app_tab.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';
import 'package:shuttlesense/data/fixtures/fixture_pose.dart';
import 'package:shuttlesense/domain/player_profile.dart';
import 'package:shuttlesense/domain/pose.dart';
import 'package:shuttlesense/domain/stroke_recogniser.dart';
import 'package:shuttlesense/domain/upload_rules.dart';
import 'package:shuttlesense/features/auth/auth_controller.dart';
import 'package:shuttlesense/features/live/live_controls.dart';
import 'package:shuttlesense/features/live/live_pose_controller.dart';
import 'package:shuttlesense/features/live/live_source_bar.dart';
import 'package:shuttlesense/features/live/live_viewfinder.dart';
import 'package:shuttlesense/features/live/save_session_sheet.dart';
import 'package:shuttlesense/features/settings/height_dialog.dart';
import 'package:shuttlesense/services/pose/live_pose_source.dart';
import 'package:shuttlesense/services/stroke/stroke_model.dart';
import 'package:shuttlesense/widgets/page_scaffold.dart';
import 'package:shuttlesense/widgets/pills.dart';

/// Stitch `live_camera_analysis` (plan F3–F7).
///
/// Where a live pose source exists it shows the real skeleton, FPS and
/// framing: web uses the webcam or a local video file (MediaPipe JS),
/// Android/iOS the camera (ML Kit). Elsewhere it runs in demo mode with the
/// mock-up pose and sample numbers, clearly marked DEMO. Swing speed is an
/// estimate from 3D landmarks (S3); strokes are named by a small model
/// trained on public match data (S4).
class LiveScreen extends ConsumerStatefulWidget {
  const LiveScreen({super.key});

  @override
  ConsumerState<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends ConsumerState<LiveScreen> {
  late final LivePoseSource _source = ref.read(livePoseSourceProvider);
  // A PC webcam faces the user, so the web preview starts mirrored.
  late final LivePoseController _camera = LivePoseController(
    _source,
    initialInput: const CameraInput(front: kIsWeb),
  )..addListener(_onCameraChanged);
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
    _configureSwing(ref.read(authControllerProvider));
    if (!_demo) unawaited(_loadStrokeModel());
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

  Future<void> _chooseVideo() async {
    // No await before this call: the browser only opens the file dialog
    // during the tap.
    await _camera.chooseVideoFile();
  }

  /// Text over the viewfinder: an error, or progress while starting.
  String? get _viewfinderMessage {
    if (_camera.error case final error?) return error;
    if (_camera.isStarting) {
      return _camera.isVideoFile
          ? 'Opening video…'
          : 'Starting camera and pose model…';
    }
    return null;
  }

  String get _bannerStatus {
    if (_recording) return '${formatTimestamp(_elapsed)} · REC';
    if (_demo) return 'Demo pose';
    if (_camera.strokeCount case final count when count > 0) {
      return count == 1 ? '1 stroke' : '$count strokes';
    }
    if (_camera.isStarting) return 'Starting…';
    if (!_camera.isRunning) return 'Stopped';
    return _camera.isVideoFile ? 'Video' : 'Ready';
  }

  /// The latest stroke's name, or "NOT SURE" when the model's best guess is
  /// too weak to show.
  String? get _strokeLabel => switch (_camera.stroke) {
    null => null,
    RecognisedStroke(:final type) => type?.label.toUpperCase() ?? 'NOT SURE',
  };

  String? get _strokeConfidence => switch (_camera.stroke) {
    RecognisedStroke(type: != null, :final confidence) =>
      '${(confidence * 100).round()}% conf',
    _ => null,
  };

  /// Recording saves a live session, so it needs the running camera (a
  /// video file goes through Upload instead). A recording in progress can
  /// always be stopped.
  bool get _canRecord =>
      _recording || _demo || (_camera.isRunning && !_camera.isVideoFile);

  void _notYet(String what) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$what arrives in a later phase.')));
  }

  void _configureSwing(PlayerProfile? profile) => _camera.configureSwing(
    rightHanded: profile?.handedness != Handedness.left,
    heightCm: profile?.heightCm,
  );

  /// Without the model the screen still works, only strokes stay unnamed.
  Future<void> _loadStrokeModel() async {
    try {
      final model = await ref.read(strokeModelProvider.future);
      if (mounted) _camera.useStrokeModel(model);
    } on Object catch (e) {
      debugPrint('Stroke model failed to load: $e');
    }
  }

  Future<void> _setHeight() async {
    final auth = ref.read(authControllerProvider.notifier);
    final cm = await showHeightDialog(
      context,
      initial: ref.read(authControllerProvider)?.heightCm,
    );
    if (cm == null || !mounted) return;
    final saved = await auth.updateProfile((p) => p.copyWith(heightCm: cm));
    if (!saved && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Couldn't save your height. Try again.")),
      );
    }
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
    ref.listen(authControllerProvider, (_, next) => _configureSwing(next));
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
          // Always mounted (not only while running): removing the web
          // <video> from the page aborts its playback.
          preview: _demo ? null : _source.buildPreview(),
          previewAspectRatio: _demo || !_camera.isRunning
              ? null
              : _source.previewAspectRatio,
          isVideoFile: _camera.isVideoFile,
          isPlayerLost: _camera.isPlayerLost,
          isChoosingPlayer: _camera.isChoosingPlayer,
          onChoosePlayer: _camera.canChoosePlayer ? _camera.choosePlayer : null,
          onRetry: !_demo && _camera.error != null && !_camera.isStarting
              ? () => unawaited(_camera.retry())
              : null,
          frame: _demo ? _demoFrame : _camera.frame,
          rightHanded: rightHanded,
          calibrated: calibrated,
          message: _demo ? null : _viewfinderMessage,
          banner: StrokeBanner(
            label: _demo ? 'SMASH' : _strokeLabel,
            detail: _demo ? '94% conf' : _strokeConfidence,
            trailing: _bannerStatus,
          ),
        ),
        if (!_demo && _camera.supportsVideoFile)
          LiveSourceBar(
            isVideoFile: _camera.isVideoFile,
            videoName: _camera.videoFile?.name,
            onUseCamera: () => unawaited(_camera.useCamera()),
            onChooseVideo: () => unawaited(_chooseVideo()),
            isChoosingPlayer: _camera.isChoosingPlayer,
            onChoosingPlayer: _camera.canChoosePlayer
                ? _camera.setChoosingPlayer
                : null,
          ),
        LiveSpeedCards(
          demo: _demo,
          swing: _camera.swing,
          active: _camera.isRunning,
          onSetHeight: () => unawaited(_setHeight()),
        ),
        LiveControls(
          recording: _recording,
          elapsed: _elapsed,
          onRecord: _canRecord ? _toggleRecording : null,
          onFlip: _demo || _camera.isVideoFile
              ? null
              : () => unawaited(_camera.flip()),
          onCalibrate: () => _notYet('Court-corner calibration'),
        ),
        if (_demo)
          Text(
            "Demo mode: live pose isn't available on this platform. It "
            'runs in Chrome (webcam or video file) and on Android.',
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

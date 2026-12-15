import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/data/providers.dart';
import 'package:shuttlesense/domain/swing_tracker.dart';
import 'package:shuttlesense/domain/upload_rules.dart';
import 'package:shuttlesense/widgets/cards.dart';
import 'package:shuttlesense/widgets/pills.dart';

/// Estimated swing speed tiles under the Live viewfinder (plan §0.5, v1.4:
/// wrist speed labelled "Est.", no shuttle tile).
class LiveSpeedCards extends ConsumerWidget {
  const LiveSpeedCards({
    required this.demo,
    required this.swing,
    required this.active,
    required this.onSetHeight,
    super.key,
  });

  final bool demo;
  final SwingState swing;

  /// True while the camera or video is running.
  final bool active;

  /// Opens the height dialog; speed can't be scaled without it.
  final VoidCallback onSetHeight;

  static const _demoLastKmh = 41.0;
  static const _demoBestKmh = 44.0;
  static const _demoSwings = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!demo && swing.needsHeight) {
      return _SetHeightCard(onSetHeight: onSetHeight);
    }
    final unit = ref.watch(speedUnitProvider);
    final scheme = Theme.of(context).colorScheme;
    final last = demo ? _demoLastKmh : swing.lastSwing?.peakKmh;
    final best = demo ? _demoBestKmh : swing.maxKmh;
    final count = demo ? _demoSwings : swing.swingCount;
    final caption = switch (last) {
      _ when demo => 'Wrist peak · demo value',
      _ when swing.calibrating && active => 'Measuring your body…',
      null => 'Swing to measure',
      _ => 'Wrist peak at impact',
    };
    return EqualHeightRow(
      children: [
        MetricTile(
          label: 'Swing speed',
          value: last == null ? '—' : unit.format(last),
          unit: unit.label,
          caption: caption,
          valueColor: scheme.primary,
          trailing: const EstBadge(),
        ),
        MetricTile(
          label: 'Best swing',
          value: best == null ? '—' : unit.format(best),
          unit: unit.label,
          caption: count == 1 ? '1 swing' : '$count swings',
          valueColor: scheme.secondary,
          trailing: Icon(Symbols.speed, size: 18, color: scheme.secondary),
        ),
      ],
    );
  }
}

class _SetHeightCard extends StatelessWidget {
  const _SetHeightCard({required this.onSetHeight});

  final VoidCallback onSetHeight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      child: Row(
        children: [
          Icon(Symbols.height, color: theme.colorScheme.primary),
          const SizedBox(width: AppSpacing.gutterSm),
          Expanded(
            child: Text(
              'Set your height to estimate swing speed.',
              style: theme.textTheme.bodyMedium,
            ),
          ),
          TextButton(onPressed: onSetHeight, child: const Text('Set height')),
        ],
      ),
    );
  }
}

/// Flip · Record · Calibrate row under the Live viewfinder.
class LiveControls extends StatelessWidget {
  const LiveControls({
    super.key,
    required this.recording,
    required this.elapsed,
    required this.onRecord,
    required this.onFlip,
    required this.onCalibrate,
  });

  final bool recording;
  final Duration elapsed;
  final VoidCallback? onRecord;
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

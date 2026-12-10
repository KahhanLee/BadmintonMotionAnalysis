import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/data/providers.dart';
import 'package:shuttlesense/domain/upload_rules.dart';
import 'package:shuttlesense/widgets/cards.dart';

/// Swing and shuttle speed tiles under the Live viewfinder.
class LiveSpeedCards extends ConsumerWidget {
  const LiveSpeedCards({required this.demo, super.key});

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

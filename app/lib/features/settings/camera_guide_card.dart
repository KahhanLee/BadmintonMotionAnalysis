import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/widgets/cards.dart';
import 'package:shuttlesense/widgets/pills.dart';

/// Camera placement guide (plan v1.4): one tripod behind the baseline. The
/// stroke model learned from that broadcast-like angle (§0.4), and swing
/// speed uses 3D landmarks, so no side view is needed (§0.5).
class CameraGuideCard extends StatelessWidget {
  const CameraGuideCard({super.key});

  static const _description =
      'Tripod about 3 m behind the baseline, centred, phone in landscape at '
      'chest height. The same angle the stroke model learned from.';

  static const _tips = [
    'Keep your full body, head to shoes, inside the frame',
    'Set your height in Settings for swing speed',
    'Good light, and keep the phone still',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CardTitle(
            'Camera Placement Guide',
            subtitle: 'Back view',
            trailing: TagPill('Tripod'),
          ),
          const SizedBox(height: AppSpacing.gutterSm),
          Text(_description, style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.gutterSm),
          for (final tip in _tips)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Icon(
                    Symbols.check_circle,
                    size: 18,
                    fill: 1,
                    color: scheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.gutterSm),
                  Expanded(child: Text(tip, style: theme.textTheme.bodySmall)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

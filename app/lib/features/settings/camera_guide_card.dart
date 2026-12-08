import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/widgets/cards.dart';
import 'package:shuttlesense/widgets/pills.dart';

/// Camera placement guide (side view at the net, back view behind).
class CameraGuideCard extends StatefulWidget {
  const CameraGuideCard({super.key});

  @override
  State<CameraGuideCard> createState() => _CameraGuideCardState();
}

class _CameraGuideCardState extends State<CameraGuideCard> {
  int _view = 0;

  static const _views = [
    (
      'Side View',
      'Tripod at the net post, 1.5 m high, facing across the court. Best for '
          'swing speed and stroke type.',
    ),
    (
      'Back View',
      'Tripod 3 m behind the baseline, centred. Best for footwork and '
          'court coverage.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (_, description) = _views[_view];
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CardTitle(
            'Camera Placement Guide',
            trailing: TagPill('Tripod'),
          ),
          const SizedBox(height: AppSpacing.gutterSm),
          SegmentedTabs(
            labels: [for (final (label, _) in _views) label],
            selectedIndex: _view,
            onChanged: (i) => setState(() => _view = i),
          ),
          const SizedBox(height: AppSpacing.gutterSm),
          Text(description, style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.gutterSm),
          for (final tip in const [
            'Keep full body from head to shoes inside frame',
            'Use 120/240 FPS slow-mo for accurate shuttle speed',
          ])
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

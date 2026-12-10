import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/widgets/pills.dart';

/// Camera ↔ video-file switch for the Live screen (plan §0.3: the pose
/// pipeline takes the webcam or a recorded video, e.g. a match filmed from
/// behind the baseline).
class LiveSourceBar extends StatelessWidget {
  const LiveSourceBar({
    required this.isVideoFile,
    required this.videoName,
    required this.onUseCamera,
    required this.onChooseVideo,
    super.key,
  });

  final bool isVideoFile;

  /// The playing file's name, or null before one is picked.
  final String? videoName;

  final VoidCallback onUseCamera;

  /// Opens the file dialog. Runs straight from the tap so the browser
  /// allows it.
  final VoidCallback onChooseVideo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedTabs(
          labels: const ['Camera', 'Video file'],
          selectedIndex: isVideoFile ? 1 : 0,
          onChanged: (index) {
            if (index == 0) {
              onUseCamera();
            } else if (!isVideoFile) {
              onChooseVideo();
            }
          },
        ),
        if (isVideoFile) ...[
          const SizedBox(height: AppSpacing.gutterSm),
          Row(
            children: [
              Icon(Symbols.movie, size: 18, color: scheme.onSurfaceVariant),
              const SizedBox(width: AppSpacing.gutterSm),
              Expanded(
                child: Text(
                  videoName ?? 'No video chosen',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              TextButton(
                onPressed: onChooseVideo,
                child: const Text('Change video'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

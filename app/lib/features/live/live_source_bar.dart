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
    this.isChoosingPlayer = false,
    this.onChoosingPlayer,
    super.key,
  });

  final bool isVideoFile;

  /// The playing file's name, or null before one is picked.
  final String? videoName;

  final VoidCallback onUseCamera;

  /// Opens the file dialog. Runs straight from the tap so the browser
  /// allows it.
  final VoidCallback onChooseVideo;

  /// The video is paused and waits for a tap on a player.
  final bool isChoosingPlayer;

  /// Starts or cancels choosing a player; null while no video is running.
  final ValueChanged<bool>? onChoosingPlayer;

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
          const SizedBox(height: AppSpacing.gutterSm),
          OutlinedButton.icon(
            onPressed: switch (onChoosingPlayer) {
              null => null,
              final onChoosing => () => onChoosing(!isChoosingPlayer),
            },
            icon: Icon(
              isChoosingPlayer ? Symbols.close : Symbols.person_search,
            ),
            label: Text(isChoosingPlayer ? 'Cancel' : 'Choose player'),
          ),
          const SizedBox(height: AppSpacing.gutterSm),
          Text(
            isChoosingPlayer
                ? 'Paused. Tap the player you want to follow in the picture.'
                : 'The app follows the player with the ring. Wrong person? '
                      'Choose the right one.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

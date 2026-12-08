import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';
import 'package:shuttlesense/domain/session.dart';
import 'package:shuttlesense/domain/stroke.dart';
import 'package:shuttlesense/domain/upload_rules.dart';
import 'package:shuttlesense/widgets/pills.dart';

/// Video replay card with impact markers on the seek bar. S1 has no real
/// video yet, so the frame is a dark placeholder; S7 plugs in the player.
class ReportVideoCard extends StatelessWidget {
  const ReportVideoCard({
    required this.session,
    required this.strokes,
    required this.focus,
    required this.focusNumber,
    super.key,
  });

  final Session session;

  /// Strokes in time order, for the markers.
  final List<StrokeEvent> strokes;
  final StrokeEvent? focus;

  /// 1-based impact number of [focus].
  final int? focusNumber;

  @override
  Widget build(BuildContext context) =>
      VideoOverlayTheme(child: Builder(builder: _content));

  Widget _content(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final mono = context.monoStyles.small.copyWith(
      color: scheme.onInverseSurface,
    );
    final total = session.duration.inMilliseconds;
    final at = focus?.impactAt ?? Duration.zero;
    final progress = total == 0 ? 0.0 : at.inMilliseconds / total;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [scheme.primaryContainer, scheme.inverseSurface],
            ),
          ),
          child: Stack(
            children: [
              Center(
                child: Icon(
                  Symbols.sports_tennis,
                  size: 64,
                  color: scheme.onInverseSurface.withValues(alpha: 0.25),
                ),
              ),
              if (focus case final focus?)
                Positioned(
                  top: 10,
                  left: 10,
                  child: HudPill(
                    label: 'Impact #$focusNumber · ${focus.type.label}',
                    dotColor: context.extraColors.accent,
                  ),
                ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 10,
                child: Column(
                  children: [
                    _SeekBar(
                      progress: progress,
                      markers: [
                        for (final s in strokes)
                          (
                            total == 0
                                ? 0.0
                                : s.impactAt.inMilliseconds / total,
                            s.type == StrokeType.smash,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Symbols.play_arrow,
                          size: 20,
                          color: scheme.onInverseSurface,
                        ),
                        const SizedBox(width: 4),
                        Text(formatTimestamp(at), style: mono),
                        const Spacer(),
                        Text(formatTimestamp(session.duration), style: mono),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SeekBar extends StatelessWidget {
  const _SeekBar({required this.progress, required this.markers});

  final double progress;

  /// (position 0..1, isSmash).
  final List<(double, bool)> markers;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = context.extraColors.accent;
    return SizedBox(
      height: 8,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          return Stack(
            children: [
              Container(
                decoration: ShapeDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
                  shape: const StadiumBorder(),
                ),
              ),
              FractionallySizedBox(
                widthFactor: progress.clamp(0, 1),
                child: Container(
                  decoration: ShapeDecoration(
                    color: scheme.inversePrimary,
                    shape: const StadiumBorder(),
                  ),
                ),
              ),
              // Thin ticks: smashes stand out in the accent colour, other
              // strokes stay faint so 40+ markers don't turn into noise.
              for (final (pos, isSmash) in markers)
                Positioned(
                  left: (pos.clamp(0, 1) * w - 1).clamp(0, w - 2),
                  top: isSmash ? 0 : 2,
                  bottom: isSmash ? 0 : 2,
                  child: Container(
                    width: isSmash ? 2 : 1.5,
                    color: isSmash
                        ? accent
                        : scheme.onInverseSurface.withValues(alpha: 0.45),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

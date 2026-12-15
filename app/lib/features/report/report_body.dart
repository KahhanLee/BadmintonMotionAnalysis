import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shuttlesense/core/feature_flags.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/data/providers.dart';
import 'package:shuttlesense/domain/session.dart';
import 'package:shuttlesense/domain/stroke.dart';
import 'package:shuttlesense/features/report/widgets/report_video_card.dart';
import 'package:shuttlesense/features/report/widgets/speed_charts.dart';
import 'package:shuttlesense/features/report/widgets/stroke_timeline.dart';
import 'package:shuttlesense/widgets/cards.dart';
import 'package:shuttlesense/widgets/page_scaffold.dart';
import 'package:shuttlesense/widgets/pills.dart';
import 'package:shuttlesense/widgets/screen_header.dart';

/// The report for one session. Keeps the selected stroke so the video card
/// and the timeline stay in sync.
class ReportBody extends ConsumerStatefulWidget {
  const ReportBody({required this.session, required this.isDetail, super.key});

  final Session session;

  /// Opened from History (shows a back arrow) rather than the Report tab.
  final bool isDetail;

  @override
  ConsumerState<ReportBody> createState() => _ReportBodyState();
}

class _ReportBodyState extends ConsumerState<ReportBody> {
  int _tab = 0;
  StrokeType? _filter;
  StrokeEvent? _selected;

  /// Strokes in time order (the session stores newest first).
  late List<StrokeEvent> _chronological = _sortChronologically();

  @override
  void didUpdateWidget(ReportBody old) {
    super.didUpdateWidget(old);
    if (old.session.id != widget.session.id) {
      _chronological = _sortChronologically();
      _selected = null;
      _filter = null;
    }
  }

  List<StrokeEvent> _sortChronologically() =>
      [...widget.session.strokes]
        ..sort((a, b) => a.impactAt.compareTo(b.impactAt));

  /// The stroke shown on the video: the selected one, else the fastest.
  StrokeEvent? get _focus {
    if (_selected case final selected?) return selected;
    StrokeEvent? best;
    for (final s in _chronological) {
      if (best == null || _speedOf(s) > _speedOf(best)) best = s;
    }
    return best;
  }

  /// Shuttle speed when shown (plan v1.4), else the swing speed.
  static double _speedOf(StrokeEvent s) =>
      (FeatureFlags.showShuttleSpeed ? s.shuttleKmh : null) ?? s.swingKmh;

  void _share() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Share & export arrives in v1.1.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    final unit = ref.watch(speedUnitProvider);
    final theme = Theme.of(context);
    final focus = _focus;
    final subtitle = [s.name, ?s.courtLabel, '${s.fps} FPS'].join(' · ');
    final maxSmash = FeatureFlags.showShuttleSpeed ? s.maxSmashKmh : null;
    final avgSwing = s.avgSwingKmh;
    return PageScaffold(
      header: ScreenHeader(
        title: 'Session Report',
        subtitle: subtitle,
        showBack: widget.isDetail,
        actions: [
          IconButton(
            tooltip: 'Share',
            onPressed: _share,
            icon: const Icon(Symbols.ios_share),
          ),
          const SettingsAvatarButton(),
        ],
      ),
      children: [
        ReportVideoCard(
          session: s,
          strokes: _chronological,
          focus: focus,
          focusNumber: focus == null ? null : _chronological.indexOf(focus) + 1,
        ),
        Wrap(
          spacing: AppSpacing.gutterXs,
          runSpacing: AppSpacing.gutterXs,
          children: [
            TagPill(s.matchType.label),
            TagPill(s.source == SessionSource.live ? 'Live' : 'Upload'),
            if (s.score case final score?)
              TagPill('${score.playerWon ? 'Win' : 'Loss'} $score'),
          ],
        ),
        EqualHeightRow(
          children: [
            MetricTile(
              compact: true,
              label: 'Strokes',
              value: '${s.totalStrokes}',
              caption: '${s.strokeClassCount} classes',
            ),
            if (maxSmash != null)
              MetricTile(
                compact: true,
                label: 'Max smash',
                value: unit.format(maxSmash),
                caption: unit.label,
                valueColor: theme.colorScheme.secondary,
                trailing: s.isHighFps ? null : const EstBadge(),
              )
            else
              MetricTile(
                compact: true,
                label: 'Max swing',
                value: unit.format(s.maxSwingKmh ?? 0),
                caption: unit.label,
                valueColor: theme.colorScheme.secondary,
                trailing: const EstBadge(),
              ),
            MetricTile(
              compact: true,
              label: 'Avg swing',
              value: avgSwing == null ? '—' : unit.format(avgSwing),
              caption: unit.label,
              valueColor: theme.colorScheme.primary,
              trailing: const EstBadge(),
            ),
          ],
        ),
        SegmentedTabs(
          labels: const ['Timeline', 'Speed Charts'],
          selectedIndex: _tab,
          onChanged: (i) => setState(() => _tab = i),
        ),
        if (_tab == 0)
          StrokeTimeline(
            session: s,
            filter: _filter,
            selected: _selected,
            onFilter: (f) => setState(() => _filter = f),
            onSelect: (stroke) => setState(() => _selected = stroke),
          )
        else
          SpeedCharts(session: s),
      ],
    );
  }
}

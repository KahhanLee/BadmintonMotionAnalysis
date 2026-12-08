import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shuttlesense/core/router/app_tab.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/data/providers.dart';
import 'package:shuttlesense/domain/session.dart';
import 'package:shuttlesense/features/report/report_body.dart';
import 'package:shuttlesense/widgets/async_view.dart';
import 'package:shuttlesense/widgets/cards.dart';
import 'package:shuttlesense/widgets/page_scaffold.dart';
import 'package:shuttlesense/widgets/screen_header.dart';

/// Stitch `session_report_timeline` (plan F10).
///
/// With no [sessionId] (the Report tab) it shows the newest session.
class ReportScreen extends ConsumerWidget {
  const ReportScreen({this.sessionId, super.key});

  final String? sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = sessionId;
    final session = id == null
        ? ref.watch(latestSessionProvider)
        : ref.watch(sessionByIdProvider(id));
    return AsyncView<Session?>(
      value: session,
      data: (s) => s == null
          ? _EmptyReport(isDetail: id != null)
          : ReportBody(session: s, isDetail: id != null),
    );
  }
}

class _EmptyReport extends StatelessWidget {
  const _EmptyReport({required this.isDetail});

  final bool isDetail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PageScaffold(
      header: ScreenHeader(
        title: 'Session Report',
        showBack: isDetail,
        actions: const [SettingsAvatarButton()],
      ),
      children: [
        SectionCard(
          child: Column(
            children: [
              Icon(
                Symbols.analytics,
                size: 40,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: AppSpacing.gutterSm),
              Text(
                isDetail ? 'Session not found' : 'No sessions yet',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.gutterXs),
              Text(
                'Record a live session or upload a clip to see your report.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        FilledButton.icon(
          onPressed: () => context.go(AppTab.live.path),
          icon: const Icon(Symbols.videocam),
          label: const Text('Record live'),
        ),
        OutlinedButton.icon(
          onPressed: () => context.go(AppTab.upload.path),
          icon: const Icon(Symbols.upload_file),
          label: const Text('Upload a clip'),
        ),
      ],
    );
  }
}

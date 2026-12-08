import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';

/// Phone-width content column used by every screen. On wide web windows the
/// content stays phone-sized and centred, like the 390 px Stitch frames.
class PageScaffold extends StatelessWidget {
  const PageScaffold({
    required this.children,
    this.header,
    this.gap = AppSpacing.gutterMd,
    this.bottom,
    super.key,
  });

  /// Optional header above the scrolling content (e.g. [ScreenHeader]).
  final Widget? header;
  final List<Widget> children;
  final double gap;

  /// Optional widget pinned below the scroll area (e.g. a primary button).
  final Widget? bottom;

  static const maxContentWidth = 480.0;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxContentWidth),
          child: Column(
            children: [
              ?header,
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageMargin,
                    AppSpacing.gutterSm,
                    AppSpacing.pageMargin,
                    AppSpacing.gutterLg,
                  ),
                  itemCount: children.length,
                  separatorBuilder: (_, _) => SizedBox(height: gap),
                  itemBuilder: (_, i) => children[i],
                ),
              ),
              if (bottom case final bottom?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageMargin,
                    0,
                    AppSpacing.pageMargin,
                    AppSpacing.gutterMd,
                  ),
                  child: SizedBox(width: double.infinity, child: bottom),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

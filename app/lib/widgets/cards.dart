import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';

/// Stitch `card-elevated`: white (surface-container-lowest) rounded card.
class SectionCard extends StatelessWidget {
  const SectionCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.gutterMd),
    this.color,
    this.onTap,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? Theme.of(context).colorScheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Row of cards that all take the height of the tallest one (Stitch grids
/// use `items-stretch`), with a gutter between them.
class EqualHeightRow extends StatelessWidget {
  const EqualHeightRow({
    required this.children,
    this.gap = AppSpacing.gutterSm,
    super.key,
  });

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, child) in children.indexed) ...[
            if (i > 0) SizedBox(width: gap),
            Expanded(child: child),
          ],
        ],
      ),
    );
  }
}

/// Stitch `button-icon`: round, light grey, 40 px.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      style: IconButton.styleFrom(
        backgroundColor: scheme.surfaceContainerLow,
        foregroundColor: scheme.onSurface,
        disabledBackgroundColor: scheme.surfaceContainerLow,
        fixedSize: const Size(40, 40),
      ),
    );
  }
}

/// Card title row: title on the left, optional trailing widget.
class CardTitle extends StatelessWidget {
  const CardTitle(this.title, {this.subtitle, this.trailing, super.key});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleMedium),
              if (subtitle case final subtitle?)
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Small stat card: label, big mono number, caption (Stitch KPI tiles).
class MetricTile extends StatelessWidget {
  const MetricTile({
    required this.label,
    required this.value,
    this.unit,
    this.caption,
    this.valueColor,
    this.trailing,
    this.compact = false,
    super.key,
  });

  final String label;
  final String value;

  /// Shown next to the number, e.g. "km/h".
  final String? unit;

  /// Shown under the number, e.g. "Wrist peak at impact".
  final String? caption;
  final Color? valueColor;

  /// Top-right corner, e.g. an icon or the EST. badge.
  final Widget? trailing;

  /// Tighter padding for 3-column rows.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return SectionCard(
      padding: EdgeInsets.all(compact ? 12 : AppSpacing.gutterMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(color: muted),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: AppSpacing.gutterXs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  value,
                  style: context.monoStyles.large.copyWith(
                    color: valueColor ?? theme.colorScheme.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (unit case final unit?) ...[
                const SizedBox(width: AppSpacing.gutterXs),
                Text(
                  unit,
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ],
            ],
          ),
          if (caption case final caption?) ...[
            const SizedBox(height: AppSpacing.gutterXs),
            Text(
              caption,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ],
        ],
      ),
    );
  }
}

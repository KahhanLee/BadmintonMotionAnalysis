import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/core/theme/app_theme.dart';

/// One Stitch pill chip: filled green when selected, grey otherwise.
class Pill extends StatelessWidget {
  const Pill({
    required this.label,
    required this.selected,
    this.onTap,
    this.icon,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? scheme.onPrimary : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? scheme.primary : scheme.surfaceContainer,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon case final icon?) ...[
                  Icon(icon, size: 15, color: fg),
                  const SizedBox(width: AppSpacing.gutterXs),
                ],
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A row of pills where exactly one is selected (Singles / Doubles / Drill).
class PillChoice<T> extends StatelessWidget {
  const PillChoice({
    required this.options,
    required this.selected,
    required this.onChanged,
    required this.labelOf,
    this.scrollable = false,
    super.key,
  });

  final List<T> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final String Function(T) labelOf;

  /// Horizontal scrolling for long filter rows.
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final pills = [
      for (final option in options)
        Pill(
          label: labelOf(option),
          selected: option == selected,
          onTap: () => onChanged(option),
        ),
    ];
    if (!scrollable) {
      return Wrap(
        spacing: AppSpacing.gutterXs,
        runSpacing: AppSpacing.gutterXs,
        children: pills,
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (i, pill) in pills.indexed) ...[
            if (i > 0) const SizedBox(width: AppSpacing.gutterXs),
            pill,
          ],
        ],
      ),
    );
  }
}

/// Stitch segmented tabs (Timeline / Speed Charts, Sign In / Player Setup):
/// a grey track with the selected option as a white pill.
class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    super.key,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.gutterXs),
      decoration: ShapeDecoration(
        color: scheme.surfaceContainer,
        shape: const StadiumBorder(),
      ),
      child: Row(
        children: [
          for (final (i, label) in labels.indexed)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == selectedIndex,
                child: Material(
                  color: i == selectedIndex
                      ? scheme.surfaceContainerLowest
                      : Colors.transparent,
                  shape: const StadiumBorder(),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => onChanged(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: i == selectedIndex
                              ? scheme.onSurface
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Orange "EST." badge for estimated speeds (plan §2.3: warning colour).
class EstBadge extends StatelessWidget {
  const EstBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final warning = context.extraColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: ShapeDecoration(
        color: warning.withValues(alpha: 0.16),
        shape: const StadiumBorder(),
      ),
      child: Text(
        'EST.',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: warning),
      ),
    );
  }
}

/// Small rounded tag (e.g. "Cloud GPU", "1 Game", "Rank #3").
class TagPill extends StatelessWidget {
  const TagPill(this.label, {this.icon, this.color, super.key});

  final String label;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = color ?? scheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: ShapeDecoration(
        color: context.extraColors.surfaceVariant,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon case final icon?) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: fg),
          ),
        ],
      ),
    );
  }
}

/// Dark translucent status pill over video (Framing Optimal, Calibrated).
class HudPill extends StatelessWidget {
  const HudPill({required this.label, this.icon, this.dotColor, super.key});

  final String label;
  final IconData? icon;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = dotColor ?? scheme.inversePrimary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: ShapeDecoration(
        color: scheme.inverseSurface.withValues(alpha: 0.85),
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon case final icon?)
            Icon(icon, size: 14, color: accent)
          else
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
            ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: scheme.onInverseSurface),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shuttlesense/domain/user_role.dart';
import 'package:shuttlesense/features/profile/current_role_provider.dart';

/// Debug-only control for trying each role's navigation before sign-in
/// exists. Moves to the Settings screen in S1.
class DevRoleSwitcher extends ConsumerWidget {
  const DevRoleSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(currentRoleProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Dev: role', style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 4),
        SegmentedButton<UserRole>(
          segments: [
            for (final r in UserRole.values)
              ButtonSegment(value: r, label: Text(r.label)),
          ],
          selected: {role},
          onSelectionChanged: (selection) =>
              ref.read(currentRoleProvider.notifier).select(selection.first),
        ),
      ],
    );
  }
}

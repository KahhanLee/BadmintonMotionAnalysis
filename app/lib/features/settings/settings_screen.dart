import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/domain/player_profile.dart';
import 'package:shuttlesense/domain/speed_unit.dart';
import 'package:shuttlesense/domain/user_role.dart';
import 'package:shuttlesense/features/auth/auth_controller.dart';
import 'package:shuttlesense/features/settings/camera_guide_card.dart';
import 'package:shuttlesense/features/settings/height_dialog.dart';
import 'package:shuttlesense/widgets/cards.dart';
import 'package:shuttlesense/widgets/page_scaffold.dart';
import 'package:shuttlesense/widgets/pills.dart';
import 'package:shuttlesense/widgets/screen_header.dart';

/// Stitch `settings_camera_guide` (plan F12).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(authControllerProvider);
    final auth = ref.read(authControllerProvider.notifier);
    if (profile == null) return const Scaffold(body: SizedBox.shrink());
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Scaffold(
      body: PageScaffold(
        header: ScreenHeader(
          title: 'Settings & Guide',
          subtitle: '${profile.displayName} · ${profile.role.label}',
          showBack: true,
        ),
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const CardTitle('Player & Telemetry'),
                _SettingRow(
                  title: 'Handedness',
                  subtitle: 'Tracks racket wrist & mirrors AI',
                  child: PillChoice<Handedness>(
                    options: Handedness.values,
                    selected: profile.handedness,
                    labelOf: (h) => h.label,
                    onChanged: (h) =>
                        _save(context, auth, (p) => p.copyWith(handedness: h)),
                  ),
                ),
                _SettingRow(
                  title: 'Speed units',
                  subtitle: 'Applied to swing & shuttle',
                  child: PillChoice<SpeedUnit>(
                    options: SpeedUnit.values,
                    selected: profile.speedUnit,
                    labelOf: (u) => u.label,
                    onChanged: (u) =>
                        _save(context, auth, (p) => p.copyWith(speedUnit: u)),
                  ),
                ),
                _SettingRow(
                  title: 'Height',
                  subtitle: 'Speed scale when court lines are cropped',
                  child: TextButton(
                    onPressed: () async {
                      final cm = await showHeightDialog(
                        context,
                        initial: profile.heightCm,
                      );
                      if (cm != null && context.mounted) {
                        await _save(
                          context,
                          auth,
                          (p) => p.copyWith(heightCm: cm),
                        );
                      }
                    },
                    child: Text(
                      profile.heightCm == null
                          ? 'Add'
                          : '${profile.heightCm?.round()} cm',
                    ),
                  ),
                ),
                _SettingRow(
                  title: 'Skill level',
                  subtitle: 'Changes your tabs and home screen',
                  child: PillChoice<UserRole>(
                    options: UserRole.values,
                    selected: profile.role,
                    labelOf: (r) => r.label,
                    onChanged: (r) =>
                        _save(context, auth, (p) => p.copyWith(role: r)),
                  ),
                ),
              ],
            ),
          ),
          const CameraGuideCard(),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CardTitle('Privacy & Storage'),
                const SizedBox(height: AppSpacing.gutterSm),
                Row(
                  children: [
                    Icon(
                      Symbols.verified_user,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.gutterSm),
                    Expanded(
                      child: Text(
                        'Live analysis runs 100% on-device. Only clips you '
                        'upload leave your phone.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: auth.signOut,
            icon: const Icon(Symbols.logout),
            label: const Text('Sign out'),
          ),
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
            ),
            onPressed: () => _confirmDelete(context),
            icon: const Icon(Symbols.delete_forever),
            label: const Text('Delete Account & All Data'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
          'This permanently deletes your profile, sessions and uploaded '
          'videos. It cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account deletion is connected to Supabase in S5.'),
        ),
      );
    }
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.gutterMd),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.bodyMedium),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.gutterSm),
          Flexible(
            child: Align(alignment: Alignment.centerRight, child: child),
          ),
        ],
      ),
    );
  }
}

/// Saves a profile change and tells the user if it didn't stick.
Future<void> _save(
  BuildContext context,
  AuthController auth,
  PlayerProfile Function(PlayerProfile current) change,
) async {
  final saved = await auth.updateProfile(change);
  if (!saved && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Couldn't save that change. Try again.")),
    );
  }
}

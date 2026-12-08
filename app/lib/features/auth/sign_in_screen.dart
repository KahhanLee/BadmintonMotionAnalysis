import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/features/auth/widgets/player_setup_form.dart';
import 'package:shuttlesense/features/auth/widgets/sign_in_form.dart';
import 'package:shuttlesense/widgets/page_scaffold.dart';
import 'package:shuttlesense/widgets/pills.dart';

/// Stitch `sign_in_player_setup`: Sign In and Player Setup (sign-up) tabs.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      body: PageScaffold(
        children: [
          const SizedBox(height: AppSpacing.gutterLg),
          const _Brand(),
          SegmentedTabs(
            labels: const ['Sign In', 'Player Setup'],
            selectedIndex: _tab,
            onChanged: (i) => setState(() => _tab = i),
          ),
          if (_tab == 0) const SignInForm() else const PlayerSetupForm(),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Symbols.verified_user, size: 16, color: scheme.primary),
              const SizedBox(width: AppSpacing.gutterXs),
              Flexible(
                child: Text(
                  'On-device pose AI · Live camera footage never leaves '
                  'your phone',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: scheme.primary,
          child: Icon(Symbols.sports_tennis, color: scheme.onPrimary, size: 30),
        ),
        const SizedBox(height: AppSpacing.gutterSm),
        Text('ShuttleSense AI', style: theme.textTheme.displayMedium),
        Text(
          'See every swing. Measure every smash.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

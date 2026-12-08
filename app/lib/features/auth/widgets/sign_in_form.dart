import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shuttlesense/core/router/app_tab.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/data/fake/fake_auth_repository.dart';
import 'package:shuttlesense/domain/repositories.dart';
import 'package:shuttlesense/features/auth/auth_controller.dart';
import 'package:shuttlesense/features/auth/auth_validators.dart';
import 'package:shuttlesense/widgets/labeled_field.dart';
import 'package:shuttlesense/widgets/pills.dart';

class SignInForm extends ConsumerStatefulWidget {
  const SignInForm({super.key});

  @override
  ConsumerState<SignInForm> createState() => _SignInFormState();
}

class _SignInFormState extends ConsumerState<SignInForm> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // On success the router rebuilds for the new role and leaves this page.
      await ref
          .read(authControllerProvider.notifier)
          .signIn(email: _email.text, password: _password.text);
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _comingLater(String what) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$what arrives with Supabase in phase S5.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LabeledField(
              label: 'Email',
              controller: _email,
              validator: AuthValidators.email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
            ),
            const SizedBox(height: AppSpacing.gutterSm),
            LabeledField(
              label: 'Password',
              controller: _password,
              validator: AuthValidators.signInPassword,
              obscureText: _hidePassword,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => _submit(),
              suffix: IconButton(
                tooltip: _hidePassword ? 'Show password' : 'Hide password',
                onPressed: () => setState(() => _hidePassword = !_hidePassword),
                icon: Icon(
                  _hidePassword ? Symbols.visibility : Symbols.visibility_off,
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.push(AppRoutes.resetPassword),
                child: const Text('Forgot password?'),
              ),
            ),
            if (_error case final error?) ...[
              FormErrorText(error),
              const SizedBox(height: AppSpacing.gutterSm),
            ],
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? 'Signing in…' : 'Sign In to Court'),
            ),
            const SizedBox(height: AppSpacing.gutterMd),
            Text(
              'or continue with',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.gutterSm),
            OutlinedButton.icon(
              onPressed: () => _comingLater('Google sign-in'),
              icon: const Icon(Symbols.account_circle),
              label: const Text('Google'),
            ),
            if (kDebugMode) ...[
              const SizedBox(height: AppSpacing.gutterLg),
              _TestAccounts(onPick: (email) => _email.text = email),
            ],
          ],
        ),
      ),
    );
  }
}

/// Debug-only shortcut that fills in one of the role test accounts.
class _TestAccounts extends StatelessWidget {
  const _TestAccounts({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Dev: test accounts', style: theme.textTheme.labelSmall),
        Text(
          'S1 fake sign-in accepts any password for these accounts.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.gutterXs),
        Wrap(
          spacing: AppSpacing.gutterXs,
          runSpacing: AppSpacing.gutterXs,
          children: [
            for (final account in fakeTestAccounts)
              Pill(
                label: '${account.firstName} · ${account.role.label}',
                selected: false,
                onTap: () => onPick(account.email),
              ),
          ],
        ),
      ],
    );
  }
}

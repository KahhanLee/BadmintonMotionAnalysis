import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/core/router/app_tab.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/data/providers.dart';
import 'package:shuttlesense/features/auth/auth_validators.dart';
import 'package:shuttlesense/widgets/cards.dart';
import 'package:shuttlesense/widgets/labeled_field.dart';
import 'package:shuttlesense/widgets/page_scaffold.dart';
import 'package:shuttlesense/widgets/screen_header.dart';

/// Stitch `reset_password`.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false;
  String? _sentTo;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    final email = _email.text.trim();
    await ref.read(authRepositoryProvider).sendPasswordReset(email);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _sentTo = email;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: PageScaffold(
        header: const ScreenHeader(title: 'Reset Password', showBack: true),
        children: [
          Text(
            'Enter the email linked to your ShuttleSense AI account and we '
            'will send a password reset link.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (_sentTo case final sentTo?)
            SectionCard(
              child: Text(
                'If an account exists for $sentTo, a reset link is on its '
                'way. Check your inbox.',
                style: theme.textTheme.bodyMedium,
              ),
            )
          else
            Form(
              key: _formKey,
              child: LabeledField(
                label: 'Email',
                controller: _email,
                validator: AuthValidators.email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                onSubmitted: (_) => _send(),
              ),
            ),
          if (_sentTo == null)
            FilledButton(
              onPressed: _busy ? null : _send,
              child: Text(_busy ? 'Sending…' : 'Send Reset Link'),
            ),
          const SizedBox(height: AppSpacing.gutterXs),
          TextButton(
            onPressed: () => context.go(AppRoutes.signIn),
            child: const Text('Return to Sign In'),
          ),
        ],
      ),
    );
  }
}

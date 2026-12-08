import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/core/theme/app_spacing.dart';
import 'package:shuttlesense/domain/player_profile.dart';
import 'package:shuttlesense/domain/repositories.dart';
import 'package:shuttlesense/domain/user_role.dart';
import 'package:shuttlesense/features/auth/auth_controller.dart';
import 'package:shuttlesense/features/auth/auth_validators.dart';
import 'package:shuttlesense/widgets/labeled_field.dart';
import 'package:shuttlesense/widgets/pills.dart';

/// Sign-up: account details plus the Player Setup answers (plan F2).
class PlayerSetupForm extends ConsumerStatefulWidget {
  const PlayerSetupForm({super.key});

  @override
  ConsumerState<PlayerSetupForm> createState() => _PlayerSetupFormState();
}

class _PlayerSetupFormState extends ConsumerState<PlayerSetupForm> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _height = TextEditingController();
  Handedness _handedness = Handedness.right;
  UserRole _role = UserRole.beginner;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_email, _password, _name, _height]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .signUp(
            NewPlayer(
              email: _email.text,
              password: _password.text,
              displayName: _name.text,
              handedness: _handedness,
              role: _role,
              heightCm: AuthValidators.parseHeight(_height.text),
            ),
          );
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: AppSpacing.gutterSm);
    return Form(
      key: _formKey,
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
          gap,
          LabeledField(
            label: 'Password',
            controller: _password,
            validator: AuthValidators.newPassword,
            obscureText: true,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
          ),
          gap,
          LabeledField(
            label: 'Player name',
            controller: _name,
            validator: AuthValidators.name,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
          ),
          gap,
          _Labeled(
            label: 'Handedness',
            child: PillChoice<Handedness>(
              options: Handedness.values,
              selected: _handedness,
              labelOf: (h) => h.label,
              onChanged: (h) => setState(() => _handedness = h),
            ),
          ),
          gap,
          LabeledField(
            label: 'Height (cm)',
            controller: _height,
            validator: AuthValidators.heightCm,
            hint: 'Optional · used as speed scale',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
          ),
          gap,
          _Labeled(
            label: 'Skill level',
            child: PillChoice<UserRole>(
              options: UserRole.values,
              selected: _role,
              labelOf: (r) => r.label,
              onChanged: (r) => setState(() => _role = r),
            ),
          ),
          const SizedBox(height: AppSpacing.gutterMd),
          if (_error case final error?) ...[FormErrorText(error), gap],
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(_busy ? 'Creating…' : 'Create Profile & Start'),
          ),
        ],
      ),
    );
  }
}

class _Labeled extends StatelessWidget {
  const _Labeled({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.gutterXs),
        child,
      ],
    );
  }
}

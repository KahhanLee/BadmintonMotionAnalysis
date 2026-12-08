import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shuttlesense/features/auth/auth_validators.dart';

/// Asks for the player's height in cm. Returns null when cancelled.
Future<double?> showHeightDialog(BuildContext context, {double? initial}) {
  return showDialog<double>(
    context: context,
    builder: (_) => _HeightDialog(initial: initial),
  );
}

class _HeightDialog extends StatefulWidget {
  const _HeightDialog({this.initial});

  final double? initial;

  @override
  State<_HeightDialog> createState() => _HeightDialogState();
}

class _HeightDialogState extends State<_HeightDialog> {
  late final _controller = TextEditingController(
    text: widget.initial?.round().toString() ?? '',
  );
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final text = _controller.text.trim();
    if (text.isEmpty || !(_formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(context, AuthValidators.parseHeight(text));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Your height'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          validator: AuthValidators.heightCm,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          ],
          decoration: const InputDecoration(suffixText: 'cm', hintText: '175'),
          onFieldSubmitted: (_) => _save(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}

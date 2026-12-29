import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';
import 'own_profile.dart';

/// The longest name the database accepts.
const _maxNameLength = 80;

class NameForm extends ConsumerStatefulWidget {
  const NameForm({
    super.key,
    required this.submitLabel,
    this.initialName = '',
    this.onSaved,
  });

  final String submitLabel;
  final String initialName;
  final VoidCallback? onSaved;

  @override
  ConsumerState<NameForm> createState() => _NameFormState();
}

class _NameFormState extends ConsumerState<NameForm> {
  late final _controller = TextEditingController(text: widget.initialName);
  bool _isSaving = false;
  bool _isNameMissing = false;
  DataFailure? _failure;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    final name = _controller.text.trim();
    setState(() {
      _isNameMissing = name.isEmpty;
      _isSaving = name.isNotEmpty;
      _failure = null;
    });
    if (name.isEmpty) return;

    DataFailure? failure;
    try {
      await ref.read(ownProfileProvider.notifier).saveName(name);
    } on DataFailure catch (error) {
      failure = error;
    }
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _failure = failure;
    });
    if (failure == null) widget.onSaved?.call();
  }

  String? _errorText() {
    if (_isNameMissing) return context.l10n.nameRequired;
    if (_failure case final failure?) {
      return failureMessage(SharedLocalizations.of(context), failure);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppTextField(
          label: context.l10n.nameLabel,
          controller: _controller,
          keyboardType: TextInputType.name,
          autofillHints: const [AutofillHints.name],
          inputFormatters: [LengthLimitingTextInputFormatter(_maxNameLength)],
          enabled: !_isSaving,
          errorText: _errorText(),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: widget.submitLabel,
          isLoading: _isSaving,
          onPressed: _submit,
        ),
      ],
    );
  }
}

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';
import '../widgets/async_view.dart';
import 'address_fields.dart';
import 'address_providers.dart';

/// Adds an address, or changes [saved].
class AddressFormScreen extends ConsumerWidget {
  const AddressFormScreen({super.key, this.saved});

  final SavedAddress? saved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(saved == null ? l10n.addressAdd : l10n.addressEdit),
      ),
      body: SafeArea(
        child: AsyncView(
          value: ref.watch(areasProvider),
          onRetry: () => ref.invalidate(areasProvider),
          builder: (areas) => _AddressForm(areas: areas, saved: saved),
        ),
      ),
    );
  }
}

class _AddressForm extends ConsumerStatefulWidget {
  const _AddressForm({required this.areas, required this.saved});

  final List<ServiceArea> areas;
  final SavedAddress? saved;

  @override
  ConsumerState<_AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends ConsumerState<_AddressForm> {
  late final _label = TextEditingController(text: widget.saved?.label);
  late final _address = AddressFormController(
    areas: widget.areas,
    initial: widget.saved?.address,
  );
  bool _isLabelMissing = false;
  bool _isSaving = false;
  DataFailure? _failure;

  @override
  void dispose() {
    _label.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final label = _label.text.trim();
    final address = _address.validate();
    setState(() => _isLabelMissing = label.isEmpty);
    if (label.isEmpty || address == null) return;

    setState(() {
      _isSaving = true;
      _failure = null;
    });
    final repository = ref.read(addressRepositoryProvider);
    DataFailure? failure;
    try {
      await switch (widget.saved) {
        null => repository.add(label: label, address: address),
        final saved => repository.update(
          saved.id,
          label: label,
          address: address,
        ),
      };
    } on DataFailure catch (error) {
      failure = error;
    }
    if (!mounted) return;
    setState(() {
      _isSaving = false;
      _failure = failure;
    });
    if (failure != null) return;
    ref.invalidate(savedAddressesProvider);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
      child: Column(
        children: [
          AppTextField(
            label: l10n.addressLabel,
            hint: l10n.addressLabelHint,
            controller: _label,
            enabled: !_isSaving,
            errorText: _isLabelMissing ? l10n.addressLabelRequired : null,
            onChanged: _isLabelMissing
                ? (_) => setState(() => _isLabelMissing = false)
                : null,
            inputFormatters: [LengthLimitingTextInputFormatter(40)],
          ),
          const SizedBox(height: AppSpacing.md),
          AddressFields(controller: _address, enabled: !_isSaving),
          const SizedBox(height: AppSpacing.xl),
          if (_failure case final failure?) ...[
            Text(
              failureMessage(SharedLocalizations.of(context), failure),
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AppButton(
            label: l10n.addressSave,
            isLoading: _isSaving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}

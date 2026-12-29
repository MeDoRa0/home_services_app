import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../addresses/address_fields.dart';
import '../addresses/address_providers.dart';
import '../home/categories.dart';
import '../l10n/l10n.dart';
import '../widgets/async_view.dart';
import 'arrival_window.dart';
import 'arrival_window_field.dart';
import 'photo_strip.dart';
import 'request_providers.dart';

typedef _FormData = ({
  List<ServiceCategory> categories,
  List<ServiceArea> areas,
  List<SavedAddress> addresses,
});

final _formDataProvider = FutureProvider.autoDispose<_FormData>((ref) async {
  final categories = ref.watch(categoriesProvider.future);
  final areas = ref.watch(areasProvider.future);
  final addresses = ref.watch(savedAddressesProvider.future);
  // Fails with the first error itself, which has a message for the customer.
  await Future.wait([categories, areas, addresses]);
  return (
    categories: await categories,
    areas: await areas,
    addresses: await addresses,
  );
}, retry: (_, _) => null);

/// Creates a request on one screen, filled in from the default address.
class NewRequestScreen extends ConsumerWidget {
  const NewRequestScreen({super.key, this.categoryId});

  /// Chosen in advance when the customer comes from a category.
  final String? categoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.newRequestTitle)),
      body: SafeArea(
        child: AsyncView(
          value: ref.watch(_formDataProvider),
          onRetry: () => ref
            ..invalidate(categoriesProvider)
            ..invalidate(areasProvider)
            ..invalidate(savedAddressesProvider),
          builder: (data) => _RequestForm(data: data, categoryId: categoryId),
        ),
      ),
    );
  }
}

class _RequestForm extends ConsumerStatefulWidget {
  const _RequestForm({required this.data, required this.categoryId});

  final _FormData data;
  final String? categoryId;

  @override
  ConsumerState<_RequestForm> createState() => _RequestFormState();
}

class _RequestFormState extends ConsumerState<_RequestForm> {
  final _scroll = ScrollController();
  final _description = TextEditingController();
  late SavedAddress? _chosenAddress = widget.data.addresses
      .where((address) => address.isDefault)
      .firstOrNull;
  late final _address = AddressFormController(
    areas: widget.data.areas,
    initial: _chosenAddress?.address,
  );
  late ArrivalWindow _window = ArrivalWindow.next(ref.read(clockProvider)());
  late String? _categoryId =
      widget.data.categories.any((item) => item.id == widget.categoryId)
      ? widget.categoryId
      : null;
  List<Uint8List> _photos = const [];
  bool _showErrors = false;
  DataFailure? _failure;
  bool _isSending = false;

  bool get _isDescriptionMissing => _description.text.trim().isEmpty;

  bool get _isWindowOver => _window.isOver(ref.read(clockProvider)());

  /// What stopped the last try, shown next to the button.
  String? _problem() {
    if (_failure case final failure?) {
      return failureMessage(SharedLocalizations.of(context), failure);
    }
    if (!_showErrors) return null;
    if (_isWindowOver) return context.l10n.requestWindowOver;
    final isComplete =
        _categoryId != null && !_isDescriptionMissing && _address.isComplete;
    return isComplete ? null : context.l10n.requestIncomplete;
  }

  /// An error goes away as soon as it is corrected.
  void _onTyped() {
    if (_showErrors) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _description.addListener(_onTyped);
    _address.addListener(_onTyped);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _description.dispose();
    _address.dispose();
    super.dispose();
  }

  void _chooseAddress(SavedAddress? address) {
    setState(() => _chosenAddress = address);
    _address.fill(address?.address);
  }

  Future<void> _send() async {
    final categoryId = _categoryId;
    final address = _address.validate();
    if (categoryId == null ||
        address == null ||
        _isDescriptionMissing ||
        _isWindowOver) {
      setState(() {
        _showErrors = true;
        _failure = null;
      });
      // These two are at the top, far from the button.
      if (categoryId == null || _isDescriptionMissing) {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
      return;
    }

    setState(() {
      _showErrors = false;
      _failure = null;
      _isSending = true;
    });
    DataFailure? failure;
    try {
      await ref
          .read(requestRepositoryProvider)
          .create(
            categoryId: categoryId,
            description: _description.text.trim(),
            address: address,
            windowStart: _window.start,
            windowEnd: _window.end,
            images: _photos,
          );
    } on DataFailure catch (error) {
      failure = error;
    }
    if (!mounted) return;
    setState(() {
      _isSending = false;
      _failure = failure;
    });
    if (failure != null) return;
    ref.invalidate(ownRequestsProvider);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.requestSent)));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    final isIdle = !_isSending;
    String? errorIf(bool isWrong, String message) =>
        _showErrors && isWrong ? message : null;
    Widget title(String text) => Padding(
      padding: const EdgeInsetsDirectional.only(
        top: AppSpacing.xl,
        bottom: AppSpacing.md,
      ),
      child: Text(text, style: theme.textTheme.titleMedium),
    );

    return SingleChildScrollView(
      controller: _scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _categoryId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.requestCategory,
              errorText: errorIf(
                _categoryId == null,
                l10n.requestCategoryRequired,
              ),
            ),
            items: [
              for (final item in sortedByName(widget.data.categories, locale))
                DropdownMenuItem(
                  value: item.id,
                  child: Text(item.nameIn(locale)),
                ),
            ],
            onChanged: isIdle ? (id) => setState(() => _categoryId = id) : null,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: l10n.requestDescription,
            hint: l10n.requestDescriptionHint,
            controller: _description,
            maxLines: 4,
            enabled: isIdle,
            errorText: errorIf(
              _isDescriptionMissing,
              l10n.requestDescriptionRequired,
            ),
            inputFormatters: [LengthLimitingTextInputFormatter(1000)],
          ),
          title(l10n.photosTitle),
          PhotoStrip(
            photos: _photos,
            onChanged: isIdle
                ? (photos) => setState(() => _photos = photos)
                : null,
          ),
          title(l10n.requestAddress),
          if (widget.data.addresses.isNotEmpty) ...[
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final address in [...widget.data.addresses, null])
                  ChoiceChip(
                    label: Text(address?.label ?? l10n.requestOtherAddress),
                    selected: _chosenAddress?.id == address?.id,
                    onSelected: isIdle ? (_) => _chooseAddress(address) : null,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(l10n.requestAddressNote, style: theme.textTheme.bodySmall),
            const SizedBox(height: AppSpacing.md),
          ],
          AddressFields(controller: _address, enabled: isIdle),
          title(l10n.requestWindow),
          ArrivalWindowField(
            window: _window,
            onChanged: isIdle
                ? (window) => setState(() => _window = window)
                : null,
          ),
          const SizedBox(height: AppSpacing.xl),
          if (_problem() case final problem?) ...[
            Text(
              problem,
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.error),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          AppButton(
            label: l10n.requestSend,
            isLoading: _isSending,
            onPressed: _send,
          ),
        ],
      ),
    );
  }
}

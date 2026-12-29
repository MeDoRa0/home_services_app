import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/customer_localizations.dart';
import '../l10n/l10n.dart';
import '../router/app_router.dart';
import '../widgets/async_view.dart';
import 'address_providers.dart';

class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.addressesTitle)),
      body: SafeArea(
        child: AsyncView(
          value: ref.watch(savedAddressesProvider),
          onRetry: () => ref.invalidate(savedAddressesProvider),
          builder: (addresses) => addresses.isEmpty
              ? EmptyView(
                  icon: Icons.location_on_outlined,
                  title: l10n.addressesEmpty,
                  message: l10n.addressesEmptyHint,
                  actionLabel: l10n.addressAdd,
                  onAction: () => context.push(AppRoutes.addressForm),
                )
              : _AddressList(addresses: addresses),
        ),
      ),
    );
  }
}

enum _AddressAction { makeDefault, edit, delete }

class _AddressList extends ConsumerStatefulWidget {
  const _AddressList({required this.addresses});

  final List<SavedAddress> addresses;

  @override
  ConsumerState<_AddressList> createState() => _AddressListState();
}

class _AddressListState extends ConsumerState<_AddressList> {
  bool _isBusy = false;

  Future<void> _onAction(_AddressAction action, SavedAddress address) async {
    switch (action) {
      case _AddressAction.edit:
        await context.push(AppRoutes.addressForm, extra: address);
      case _AddressAction.makeDefault:
        await _change((repository) => repository.setDefault(address.id));
      case _AddressAction.delete:
        if (await _confirmDelete(address)) {
          await _change((repository) => repository.delete(address.id));
        }
    }
  }

  Future<void> _change(
    Future<void> Function(AddressRepository repository) change,
  ) async {
    if (!mounted) return;
    setState(() => _isBusy = true);
    final repository = ref.read(addressRepositoryProvider);
    await runOrShowFailure(context, () => change(repository));
    if (!mounted) return;
    // Also after a failure: the list may be old.
    ref.invalidate(savedAddressesProvider);
    setState(() => _isBusy = false);
  }

  Future<bool> _confirmDelete(SavedAddress address) async {
    final l10n = context.l10n;
    final isConfirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.addressDeleteQuestion(address.label)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.keep),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.addressDelete),
          ),
        ],
      ),
    );
    return isConfirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // The names are a detail here, so the list does not wait for them.
    final areas = ref.watch(areasProvider).value ?? const [];
    return ListView(
      padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
      children: [
        for (final address in widget.addresses)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.md),
            child: _AddressCard(
              address: address,
              area: areas
                  .where((area) => area.id == address.address.areaId)
                  .firstOrNull,
              onAction: _isBusy ? null : (action) => _onAction(action, address),
            ),
          ),
        AppButton(
          label: l10n.addressAdd,
          icon: Icons.add,
          variant: AppButtonVariant.secondary,
          onPressed: _isBusy ? null : () => context.push(AppRoutes.addressForm),
        ),
      ],
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({
    required this.address,
    required this.area,
    required this.onAction,
  });

  final SavedAddress address;
  final ServiceArea? area;
  final ValueChanged<_AddressAction>? onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    PopupMenuItem<_AddressAction> item(_AddressAction action, String label) =>
        PopupMenuItem(value: action, child: Text(label));

    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(address.label, style: theme.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  addressSummary(
                    l10n,
                    address.address,
                    areaName: area?.nameIn(Localizations.localeOf(context)),
                  ),
                ),
                if (address.isDefault) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.addressDefault,
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ],
            ),
          ),
          PopupMenuButton<_AddressAction>(
            enabled: onAction != null,
            onSelected: onAction,
            itemBuilder: (_) => [
              if (!address.isDefault)
                item(_AddressAction.makeDefault, l10n.addressMakeDefault),
              item(_AddressAction.edit, l10n.addressEdit),
              item(_AddressAction.delete, l10n.addressDelete),
            ],
          ),
        ],
      ),
    );
  }
}

/// The address in one line, without the parts that are empty.
String addressSummary(
  CustomerLocalizations l10n,
  Address address, {
  String? areaName,
}) => [
  ?areaName,
  address.street,
  l10n.addressBuildingNumber(address.building),
  if (address.floor case final floor?) l10n.addressFloorNumber(floor),
  if (address.apartment case final apartment?)
    l10n.addressApartmentNumber(apartment),
  ?address.landmark,
].join(l10n.listSeparator);

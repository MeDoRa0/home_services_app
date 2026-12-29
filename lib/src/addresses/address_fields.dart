import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';
import '../maps/maps_enabled.dart';
import '../router/app_router.dart';

/// The state of [AddressFields].
class AddressFormController extends ChangeNotifier {
  AddressFormController({required this._areas, Address? initial}) {
    fill(initial);
    for (final field in [_street, _building]) {
      field.addListener(_onTyped);
    }
  }

  final List<ServiceArea> _areas;
  final _street = TextEditingController();
  final _building = TextEditingController();
  final _floor = TextEditingController();
  final _apartment = TextEditingController();
  final _landmark = TextEditingController();
  String? _areaId;
  MapPin? _pin;
  bool _showErrors = false;

  bool get isComplete =>
      _areaId != null && !_isBlank(_street) && !_isBlank(_building);

  /// An error goes away as soon as it is corrected.
  void _onTyped() {
    if (_showErrors) notifyListeners();
  }

  /// Replaces every field. Null empties them.
  void fill(Address? address) {
    // The area of an old address may have been closed since.
    _areaId = _areas.any((area) => area.id == address?.areaId)
        ? address?.areaId
        : null;
    _street.text = address?.street ?? '';
    _building.text = address?.building ?? '';
    _floor.text = address?.floor ?? '';
    _apartment.text = address?.apartment ?? '';
    _landmark.text = address?.landmark ?? '';
    _pin = address?.pin;
    _showErrors = false;
    notifyListeners();
  }

  /// The typed address. Null when it is incomplete, and then the fields say
  /// what is missing.
  Address? validate() {
    final areaId = _areaId;
    if (areaId == null || !isComplete) {
      _showErrors = true;
      notifyListeners();
      return null;
    }
    return Address(
      areaId: areaId,
      street: _street.text,
      building: _building.text,
      floor: _floor.text,
      apartment: _apartment.text,
      landmark: _landmark.text,
      pin: _pin,
    );
  }

  void _setArea(String? id) {
    _areaId = id;
    notifyListeners();
  }

  void _setPin(MapPin? pin) {
    _pin = pin;
    notifyListeners();
  }

  static bool _isBlank(TextEditingController field) =>
      field.text.trim().isEmpty;

  @override
  void dispose() {
    for (final field in [_street, _building, _floor, _apartment, _landmark]) {
      field.dispose();
    }
    super.dispose();
  }
}

class AddressFields extends ConsumerWidget {
  const AddressFields({
    super.key,
    required this.controller,
    this.enabled = true,
  });

  final AddressFormController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasMaps = ref.watch(mapsEnabledProvider);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _buildFields(context, hasMaps: hasMaps),
    );
  }

  Widget _buildFields(BuildContext context, {required bool hasMaps}) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final areaId = controller._areaId;
    String? errorIf(bool isMissing, String message) =>
        controller._showErrors && isMissing ? message : null;

    return Column(
      children: [
        DropdownButtonFormField<String>(
          // The field reads its value only once.
          key: ValueKey(areaId),
          initialValue: areaId,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: l10n.addressArea,
            errorText: errorIf(areaId == null, l10n.addressAreaRequired),
          ),
          items: [
            for (final area in sortedByName(controller._areas, locale))
              DropdownMenuItem(
                value: area.id,
                child: Text(area.nameIn(locale)),
              ),
          ],
          onChanged: enabled ? controller._setArea : null,
        ),
        const SizedBox(height: AppSpacing.md),
        _field(
          controller._street,
          l10n.addressStreet,
          maxLength: 200,
          errorText: errorIf(
            AddressFormController._isBlank(controller._street),
            l10n.addressStreetRequired,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _field(
          controller._building,
          l10n.addressBuilding,
          maxLength: 40,
          errorText: errorIf(
            AddressFormController._isBlank(controller._building),
            l10n.addressBuildingRequired,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _field(
                controller._floor,
                l10n.addressFloor,
                maxLength: 20,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _field(
                controller._apartment,
                l10n.addressApartment,
                maxLength: 20,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _field(controller._landmark, l10n.addressLandmark, maxLength: 200),
        if (hasMaps) ...[
          const SizedBox(height: AppSpacing.md),
          _PinRow(
            pin: controller._pin,
            onChanged: enabled ? controller._setPin : null,
          ),
        ],
      ],
    );
  }

  Widget _field(
    TextEditingController field,
    String label, {
    required int maxLength,
    String? errorText,
  }) => AppTextField(
    label: label,
    controller: field,
    enabled: enabled,
    errorText: errorText,
    inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
  );
}

class _PinRow extends StatelessWidget {
  const _PinRow({required this.pin, required this.onChanged});

  final MapPin? pin;
  final ValueChanged<MapPin?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final onChanged = this.onChanged;
    return Row(
      children: [
        Expanded(
          child: AppButton(
            label: pin == null ? l10n.pinAdd : l10n.pinChange,
            icon: pin == null
                ? Icons.add_location_alt_outlined
                : Icons.location_on,
            variant: AppButtonVariant.secondary,
            onPressed: onChanged == null
                ? null
                : () async {
                    final chosen = await context.push<MapPin>(
                      AppRoutes.mapPin,
                      extra: pin,
                    );
                    if (chosen != null) onChanged(chosen);
                  },
          ),
        ),
        if (pin != null)
          IconButton(
            onPressed: onChanged == null ? null : () => onChanged(null),
            icon: const Icon(Icons.close),
            tooltip: l10n.pinRemove,
          ),
      ],
    );
  }
}

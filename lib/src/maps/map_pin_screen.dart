import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../l10n/l10n.dart';

const _cairo = LatLng(30.0444, 31.2357);

/// Returns the chosen [MapPin], or null when the customer goes back.
class MapPinScreen extends StatefulWidget {
  const MapPinScreen({super.key, this.initialPin});

  final MapPin? initialPin;

  @override
  State<MapPinScreen> createState() => _MapPinScreenState();
}

class _MapPinScreenState extends State<MapPinScreen> {
  late LatLng? _point = switch (widget.initialPin) {
    null => null,
    final pin => LatLng(pin.lat, pin.lng),
  };

  void _move(LatLng point) => setState(() => _point = point);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final point = _point;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.pinTitle)),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
              child: Text(l10n.pinHint, textAlign: TextAlign.center),
            ),
            Expanded(
              child: GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: point ?? _cairo,
                  zoom: point == null ? 11 : 16,
                ),
                onTap: _move,
                markers: {
                  if (point != null)
                    Marker(
                      markerId: const MarkerId('address'),
                      position: point,
                      draggable: true,
                      onDragEnd: _move,
                    ),
                },
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.all(AppSpacing.lg),
              child: AppButton(
                label: l10n.pinConfirm,
                onPressed: point == null
                    ? null
                    : () => context.pop<MapPin>((
                        lat: point.latitude,
                        lng: point.longitude,
                      )),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

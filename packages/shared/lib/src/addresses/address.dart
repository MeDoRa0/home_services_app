/// A point on the map, chosen by the customer.
typedef MapPin = ({double lat, double lng});

/// Where a service takes place. Saved addresses and requests each have their
/// own copy.
class Address {
  const Address({
    required this.areaId,
    required this.street,
    required this.building,
    this.floor,
    this.apartment,
    this.landmark,
    this.pin,
  });

  Address.fromJson(Map<String, dynamic> json)
    : areaId = json['area_id'] as String,
      street = json['street'] as String,
      building = json['building'] as String,
      floor = json['floor'] as String?,
      apartment = json['apartment'] as String?,
      landmark = json['landmark'] as String?,
      pin = switch (json) {
        {'lat': final num lat, 'lng': final num lng} => (
          lat: lat.toDouble(),
          lng: lng.toDouble(),
        ),
        _ => null,
      };

  final String areaId;
  final String street;
  final String building;
  final String? floor;
  final String? apartment;
  final String? landmark;
  final MapPin? pin;

  /// Trims the texts, as the database refuses surrounding spaces.
  Map<String, dynamic> toJson() => {
    'area_id': areaId,
    'street': street.trim(),
    'building': building.trim(),
    'floor': _textOrNull(floor),
    'apartment': _textOrNull(apartment),
    'landmark': _textOrNull(landmark),
    'lat': pin?.lat,
    'lng': pin?.lng,
  };
}

String? _textOrNull(String? value) {
  final text = value?.trim() ?? '';
  return text.isEmpty ? null : text;
}

class SavedAddress {
  const SavedAddress({
    required this.id,
    required this.label,
    required this.address,
    this.isDefault = false,
  });

  SavedAddress.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      label = json['label'] as String,
      address = Address.fromJson(json),
      isDefault = json['is_default'] as bool;

  final String id;

  /// The customer's name for it, such as "Home".
  final String label;
  final Address address;
  final bool isDefault;
}

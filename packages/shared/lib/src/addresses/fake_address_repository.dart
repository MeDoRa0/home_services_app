import '../data/data_failure.dart';
import '../data/fake_requests.dart';
import 'address.dart';
import 'address_repository.dart';

/// An in-memory [AddressRepository] for tests.
class FakeAddressRepository with FakeRequests implements AddressRepository {
  FakeAddressRepository({List<SavedAddress> addresses = const []})
    : addresses = [...addresses];

  final List<SavedAddress> addresses;

  int _added = 0;

  @override
  Future<List<SavedAddress>> getAddresses() async {
    await request();
    return [
      ...addresses.where((item) => item.isDefault),
      ...addresses.where((item) => !item.isDefault),
    ];
  }

  @override
  Future<SavedAddress> add({
    required String label,
    required Address address,
  }) async {
    await request();
    final added = SavedAddress(
      id: 'added-${++_added}',
      label: label,
      address: _stored(address),
      isDefault: !addresses.any((item) => item.isDefault),
    );
    addresses.add(added);
    return added;
  }

  @override
  Future<SavedAddress> update(
    String id, {
    required String label,
    required Address address,
  }) async {
    await request();
    final index = _indexOf(id);
    return addresses[index] = SavedAddress(
      id: id,
      label: label,
      address: _stored(address),
      isDefault: addresses[index].isDefault,
    );
  }

  @override
  Future<void> delete(String id) async {
    await request();
    addresses.removeWhere((item) => item.id == id);
  }

  @override
  Future<void> setDefault(String id) async {
    await request();
    _indexOf(id);
    for (final (index, item) in addresses.indexed) {
      addresses[index] = SavedAddress(
        id: item.id,
        label: item.label,
        address: item.address,
        isDefault: item.id == id,
      );
    }
  }

  /// Trimmed and without blank texts, like the server keeps it.
  static Address _stored(Address address) => Address.fromJson(address.toJson());

  int _indexOf(String id) {
    final index = addresses.indexWhere((item) => item.id == id);
    return index < 0 ? throw const DataFailure('NOT_FOUND') : index;
  }
}

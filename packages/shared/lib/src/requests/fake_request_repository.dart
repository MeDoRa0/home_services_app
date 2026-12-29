import 'dart:async';
import 'dart:typed_data';

import '../addresses/address.dart';
import '../data/data_failure.dart';
import '../data/fake_requests.dart';
import 'request_repository.dart';
import 'service_request.dart';

/// An in-memory [RequestRepository] for tests.
class FakeRequestRepository with FakeRequests implements RequestRepository {
  FakeRequestRepository({
    List<RequestDetails> requests = const [],
    this.available = const [],
  }) : requests = [...requests];

  /// Newest first.
  final List<RequestDetails> requests;
  List<AvailableRequest> available;

  /// The images in the last [create].
  List<Uint8List> createdImages = const [];

  /// The reason and note in the last [cancel].
  (CustomerCancelReason, String?)? cancellation;

  final _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get ownRequestChanges => _changes.stream;

  /// Reports a change made by the server or by someone else.
  void notifyChange() => _changes.add(null);

  @override
  Future<List<ServiceRequest>> getOwnRequests() async {
    await request();
    return [
      for (final details in requests)
        if (details.request.status != RequestStatus.expired) details.request,
    ];
  }

  @override
  Future<RequestDetails> getRequest(String id) async {
    await request();
    return requests[_indexOf(id)];
  }

  @override
  Future<List<String>> getMediaUrls(List<String> paths) async {
    await request();
    return [for (final path in paths) 'https://example.com/$path'];
  }

  @override
  Future<String> create({
    required String categoryId,
    required String description,
    required Address address,
    required DateTime windowStart,
    required DateTime windowEnd,
    List<Uint8List> images = const [],
  }) async {
    await request();
    createdImages = images;
    final id = 'created-${requests.length + 1}';
    requests.insert(
      0,
      RequestDetails(
        request: ServiceRequest(
          id: id,
          customerId: 'user-1',
          categoryId: categoryId,
          description: description,
          areaId: address.areaId,
          windowStart: windowStart.toUtc(),
          windowEnd: windowEnd.toUtc(),
          createdAt: DateTime.now().toUtc(),
        ),
        customerName: 'منى',
        // Trimmed and without blank texts, like the server keeps it.
        address: Address.fromJson(address.toJson()),
        mediaPaths: [
          for (final (index, _) in images.indexed) 'user-1/$id-$index.jpg',
        ],
      ),
    );
    return id;
  }

  @override
  Future<void> cancel(
    String id,
    CustomerCancelReason reason, {
    String? note,
  }) async {
    await request();
    final details = requests[_indexOf(id)];
    if (details.request.status != RequestStatus.open) {
      throw const DataFailure('REQUEST_NOT_OPEN');
    }
    cancellation = (reason, note);
    _replace(id, status: RequestStatus.cancelled);
  }

  @override
  Future<void> reschedule(
    String id, {
    required DateTime windowStart,
    required DateTime windowEnd,
  }) async {
    await request();
    _replace(
      id,
      windowStart: windowStart.toUtc(),
      windowEnd: windowEnd.toUtc(),
    );
  }

  @override
  Future<List<AvailableRequest>> getAvailableRequests() async {
    await request();
    return available;
  }

  /// Changes a request and clears its renewal deadline.
  void _replace(
    String id, {
    RequestStatus? status,
    DateTime? windowStart,
    DateTime? windowEnd,
  }) {
    final index = _indexOf(id);
    final details = requests[index];
    final old = details.request;
    requests[index] = RequestDetails(
      request: ServiceRequest(
        id: old.id,
        customerId: old.customerId,
        categoryId: old.categoryId,
        description: old.description,
        areaId: old.areaId,
        windowStart: windowStart ?? old.windowStart,
        windowEnd: windowEnd ?? old.windowEnd,
        status: status ?? old.status,
        createdAt: old.createdAt,
      ),
      customerName: details.customerName,
      address: details.address,
      mediaPaths: details.mediaPaths,
    );
  }

  int _indexOf(String id) {
    final index = requests.indexWhere((item) => item.request.id == id);
    return index < 0 ? throw const DataFailure('NOT_FOUND') : index;
  }
}

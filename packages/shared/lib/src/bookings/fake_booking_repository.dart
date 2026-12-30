import 'dart:async';

import '../data/data_failure.dart';
import '../data/fake_requests.dart';
import '../requests/service_request.dart';
import 'booking.dart';
import 'booking_repository.dart';

/// An in-memory [BookingRepository] for tests.
class FakeBookingRepository with FakeRequests implements BookingRepository {
  FakeBookingRepository({List<Booking> bookings = const []})
    : bookings = [...bookings];

  /// The latest appointment first. [confirm] returns the one of the
  /// negotiation, so a test adds it before.
  final List<Booking> bookings;

  /// The version and payment method in the last [confirm].
  (int, PaymentMethod)? confirmation;

  /// The note in the last cancellation. The reason is in the booking.
  String? cancelNote;

  BookingRules rules = const BookingRules(
    completionTimeout: Duration(hours: 1),
    absentWait: Duration(minutes: 15),
    arrivalCodeLifetime: Duration(minutes: 2),
  );

  /// The code that [confirmArrival] accepts.
  ArrivalCode arrivalCode = ArrivalCode(
    code: '12345678',
    expiresAt: DateTime.utc(2026, 3, 1, 10, 2),
  );

  final _changes = StreamController<void>.broadcast();

  /// Reports a change made by the server or by the other side.
  void notifyChange() => _changes.add(null);

  @override
  Future<Booking> getBooking(String id) async {
    await request();
    return bookings[_indexOf((item) => item.id == id)];
  }

  @override
  Stream<void> bookingChanges(String id) => _changes.stream;

  @override
  Future<Booking?> getLatestForRequest(String requestId) async {
    await request();
    return bookings.where((item) => item.requestId == requestId).firstOrNull;
  }

  @override
  Future<BookingRules> getRules() async {
    await request();
    return rules;
  }

  @override
  Future<List<Booking>> getOwnAsProvider() async {
    await request();
    return [...bookings];
  }

  @override
  Stream<void> get providerBookingChanges => _changes.stream;

  @override
  Future<String> confirm(
    String negotiationId, {
    required int version,
    required PaymentMethod paymentMethod,
  }) async {
    await request();
    final index = _indexOf((item) => item.negotiationId == negotiationId);
    confirmation = (version, paymentMethod);
    return bookings[index].id;
  }

  @override
  Future<ArrivalCode> issueArrivalCode(String id) async {
    await _requireStatus(id, {BookingStatus.onTheWay});
    return arrivalCode;
  }

  @override
  Future<void> startTrip(String id) =>
      _step(id, BookingStatus.confirmed, BookingStatus.onTheWay);

  @override
  Future<void> confirmArrival(String id, String code) async {
    await _requireStatus(id, {BookingStatus.onTheWay});
    if (code != arrivalCode.code) throw const DataFailure('CODE_INVALID');
    await _step(id, BookingStatus.onTheWay, BookingStatus.arrived);
  }

  @override
  Future<void> startWork(String id) =>
      _step(id, BookingStatus.arrived, BookingStatus.inProgress);

  @override
  Future<void> requestCompletion(String id) =>
      _step(id, BookingStatus.inProgress, BookingStatus.awaitingConfirmation);

  @override
  Future<void> resumeWork(String id) =>
      _step(id, BookingStatus.awaitingConfirmation, BookingStatus.inProgress);

  @override
  Future<void> answerCompletion(String id, {required bool isDone}) async {
    final index = await _requireStatus(id, {
      BookingStatus.awaitingConfirmation,
    });
    _replace(
      index,
      isDone ? BookingStatus.completed : BookingStatus.awaitingConfirmation,
      completionRequestedAt: bookings[index].completionRequestedAt,
      customerSaidDone: isDone,
    );
  }

  @override
  Future<void> cancelAsCustomer(
    String id,
    CustomerCancelReason reason, {
    String? note,
  }) async {
    final index = await _requireStatus(id, {
      BookingStatus.confirmed,
      BookingStatus.onTheWay,
      BookingStatus.arrived,
      BookingStatus.inProgress,
    });
    cancelNote = note;
    _replace(
      index,
      BookingStatus.cancelled,
      cancelledBy: BookingSide.customer,
      cancelReason: reason.code,
    );
  }

  @override
  Future<void> cancelAsProvider(
    String id,
    ProviderCancelReason reason, {
    String? note,
  }) async {
    final index = await _requireStatus(id, {
      BookingStatus.confirmed,
      BookingStatus.onTheWay,
      BookingStatus.arrived,
    });
    cancelNote = note;
    _replace(
      index,
      BookingStatus.cancelled,
      cancelledBy: BookingSide.provider,
      cancelReason: reason.code,
    );
  }

  Future<int> _requireStatus(String id, Set<BookingStatus> allowed) async {
    await request();
    final index = _indexOf((item) => item.id == id);
    return allowed.contains(bookings[index].status)
        ? index
        : throw const DataFailure('INVALID_TRANSITION');
  }

  Future<void> _step(String id, BookingStatus from, BookingStatus to) async {
    final index = await _requireStatus(id, {from});
    _replace(
      index,
      to,
      completionRequestedAt: to == BookingStatus.awaitingConfirmation
          ? DateTime.now().toUtc()
          : null,
    );
  }

  void _replace(
    int index,
    BookingStatus status, {
    DateTime? completionRequestedAt,
    bool? customerSaidDone,
    BookingSide? cancelledBy,
    String? cancelReason,
  }) {
    final old = bookings[index];
    bookings[index] = Booking(
      id: old.id,
      requestId: old.requestId,
      negotiationId: old.negotiationId,
      categoryId: old.categoryId,
      areaId: old.areaId,
      providerId: old.providerId,
      customerName: old.customerName,
      providerName: old.providerName,
      terms: old.terms,
      cancellationFeePiasters: old.cancellationFeePiasters,
      paymentMethod: old.paymentMethod,
      status: status,
      completionRequestedAt: completionRequestedAt,
      customerSaidDone: customerSaidDone,
      cancelledBy: cancelledBy,
      cancelReason: cancelReason,
    );
  }

  int _indexOf(bool Function(Booking item) test) {
    final index = bookings.indexWhere(test);
    return index < 0 ? throw const DataFailure('NOT_FOUND') : index;
  }
}

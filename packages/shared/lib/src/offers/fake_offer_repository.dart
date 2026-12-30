import 'dart:async';

import '../data/data_failure.dart';
import '../data/fake_requests.dart';
import 'offer.dart';
import 'offer_repository.dart';
import 'terms.dart';

/// An in-memory [OfferRepository] for tests.
class FakeOfferRepository with FakeRequests implements OfferRepository {
  /// The offers of each request, oldest first.
  final Map<String, List<ReceivedOffer>> received = {};

  /// Newest first.
  final List<OwnOffer> own = [];

  final _changes = StreamController<void>.broadcast();

  /// Reports a change made by the server or by someone else.
  void notifyChange() => _changes.add(null);

  @override
  Future<List<ReceivedOffer>> getReceivedOffers(String requestId) async {
    await request();
    return [...?received[requestId]];
  }

  @override
  Stream<void> receivedOfferChanges(String requestId) => _changes.stream;

  @override
  Future<List<OwnOffer>> getOwnOffers() async {
    await request();
    return [...own];
  }

  @override
  Stream<void> get ownOfferChanges => _changes.stream;

  @override
  Future<String> submit(
    String requestId,
    Terms terms, {
    required int cancellationFeePiasters,
  }) async {
    await request();
    if (own.any(
      (offer) =>
          offer.requestId == requestId && offer.status == OfferStatus.active,
    )) {
      throw const DataFailure('OFFER_EXISTS');
    }
    final id = 'offer-${own.length + 1}';
    own.insert(
      0,
      OwnOffer(
        id: id,
        requestId: requestId,
        categoryId: 'category-1',
        areaId: 'area-1',
        terms: terms,
        cancellationFeePiasters: cancellationFeePiasters,
        createdAt: DateTime.now().toUtc(),
      ),
    );
    return id;
  }

  @override
  Future<void> withdraw(String offerId) async {
    await request();
    final index = own.indexWhere((offer) => offer.id == offerId);
    if (index < 0) throw const DataFailure('NOT_FOUND');
    final old = own[index];
    if (old.status != OfferStatus.active) {
      throw const DataFailure('INVALID_TRANSITION');
    }
    own[index] = OwnOffer(
      id: old.id,
      requestId: old.requestId,
      categoryId: old.categoryId,
      areaId: old.areaId,
      terms: old.terms,
      cancellationFeePiasters: old.cancellationFeePiasters,
      status: OfferStatus.withdrawn,
      createdAt: old.createdAt,
    );
  }
}

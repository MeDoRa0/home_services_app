import 'dart:async';

import '../data/data_failure.dart';
import '../data/fake_requests.dart';
import '../offers/terms.dart';
import 'negotiation.dart';
import 'negotiation_repository.dart';

/// An in-memory [NegotiationRepository] for tests.
class FakeNegotiationRepository
    with FakeRequests
    implements NegotiationRepository {
  FakeNegotiationRepository({List<Negotiation> negotiations = const []})
    : negotiations = [...negotiations];

  /// Newest first. [start] opens the one with the same offer, so a test adds
  /// an ended one for each offer that it negotiates.
  final List<Negotiation> negotiations;

  final _changes = StreamController<void>.broadcast();

  /// Reports a change made by the server or by the other side.
  void notifyChange() => _changes.add(null);

  @override
  Future<Negotiation> getNegotiation(String id) async {
    await request();
    return negotiations[_indexOf((item) => item.id == id)];
  }

  @override
  Stream<void> negotiationChanges(String id) => _changes.stream;

  @override
  Future<Negotiation?> getOpenForRequest(String requestId) async {
    await request();
    return negotiations
        .where((item) => item.isOpen && item.requestId == requestId)
        .firstOrNull;
  }

  @override
  Stream<void> requestNegotiationChanges(String requestId) => _changes.stream;

  @override
  Future<List<Negotiation>> getOpenAsProvider() async {
    await request();
    return negotiations.where((item) => item.isOpen).toList();
  }

  @override
  Stream<void> get providerNegotiationChanges => _changes.stream;

  @override
  Future<String> start(String offerId) async {
    await request();
    final index = _indexOf((item) => item.offerId == offerId);
    final requestId = negotiations[index].requestId;
    if (negotiations.any(
      (item) =>
          item.isOpen && item.requestId == requestId && item.offerId != offerId,
    )) {
      throw const DataFailure('NEGOTIATION_ACTIVE');
    }
    _replace(index, status: NegotiationStatus.active);
    return negotiations[index].id;
  }

  @override
  Future<int> propose(String id, Terms terms) async {
    final index = await _openIndex(id);
    final version = negotiations[index].latest.version + 1;
    _replace(
      index,
      status: NegotiationStatus.active,
      proposal: Proposal(
        version: version,
        isMine: true,
        terms: terms,
        createdAt: DateTime.now().toUtc(),
      ),
    );
    return version;
  }

  @override
  Future<void> accept(String id, int version) async {
    final index = await _openIndex(id);
    final latest = negotiations[index].latest;
    if (latest.version != version) throw const DataFailure('TERMS_CHANGED');
    if (latest.isMine) throw const DataFailure('NOT_YOUR_TURN');
    _replace(index, status: NegotiationStatus.agreed);
  }

  @override
  Future<void> end(String id) async =>
      _replace(await _openIndex(id), status: NegotiationStatus.ended);

  Future<int> _openIndex(String id) async {
    await request();
    final index = _indexOf((item) => item.id == id);
    return negotiations[index].isOpen
        ? index
        : throw const DataFailure('INVALID_TRANSITION');
  }

  int _indexOf(bool Function(Negotiation item) test) {
    final index = negotiations.indexWhere(test);
    return index < 0 ? throw const DataFailure('NOT_FOUND') : index;
  }

  void _replace(
    int index, {
    required NegotiationStatus status,
    Proposal? proposal,
  }) {
    final old = negotiations[index];
    negotiations[index] = Negotiation(
      id: old.id,
      requestId: old.requestId,
      offerId: old.offerId,
      providerId: old.providerId,
      customerName: old.customerName,
      providerName: old.providerName,
      status: status,
      cancellationFeePiasters: old.cancellationFeePiasters,
      proposals: [...old.proposals, ?proposal],
    );
  }
}

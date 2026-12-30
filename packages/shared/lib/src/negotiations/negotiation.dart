import '../offers/terms.dart';

enum NegotiationStatus { active, agreed, confirmed, ended }

/// One set of terms in a negotiation. Version 1 is the offer itself.
class Proposal {
  const Proposal({
    required this.version,
    required this.isMine,
    required this.terms,
    required this.createdAt,
  });

  Proposal.fromJson(Map<String, dynamic> json, {required String userId})
    : version = json['version'] as int,
      isMine = json['author_id'] == userId,
      terms = Terms.fromJson(json),
      createdAt = DateTime.parse(json['created_at'] as String).toUtc();

  final int version;

  /// Whether the signed-in user wrote it. Only the other side can accept it.
  final bool isMine;
  final Terms terms;
  final DateTime createdAt;
}

/// A negotiation between the customer of a request and one provider.
class Negotiation {
  const Negotiation({
    required this.id,
    required this.requestId,
    required this.offerId,
    required this.providerId,
    required this.customerName,
    required this.providerName,
    this.status = NegotiationStatus.active,
    required this.cancellationFeePiasters,
    required this.proposals,
  });

  Negotiation.fromJson(Map<String, dynamic> json, {required String userId})
    : id = json['id'] as String,
      requestId = json['request_id'] as String,
      offerId = json['offer_id'] as String,
      providerId = json['provider_id'] as String,
      customerName = json['customer_name'] as String,
      providerName = json['provider_name'] as String,
      status = NegotiationStatus.values.byName(json['status'] as String),
      cancellationFeePiasters =
          (json['offers'] as Map<String, dynamic>)['cancellation_fee_piasters']
              as int,
      proposals = [
        for (final proposal in json['proposals'] as List)
          Proposal.fromJson(proposal as Map<String, dynamic>, userId: userId),
      ]..sort((a, b) => a.version.compareTo(b.version));

  final String id;
  final String requestId;
  final String offerId;
  final String providerId;
  final String customerName;
  final String providerName;
  final NegotiationStatus status;

  /// From the offer. It is not negotiated.
  final int cancellationFeePiasters;

  /// Oldest first, and never empty.
  final List<Proposal> proposals;

  /// The only one that can be accepted.
  Proposal get latest => proposals.last;

  /// Whether the sides can still propose, accept, and end it.
  bool get isOpen =>
      status == NegotiationStatus.active || status == NegotiationStatus.agreed;
}

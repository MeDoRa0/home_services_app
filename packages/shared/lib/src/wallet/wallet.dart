/// The commission that a provider owes, in piasters.
class Wallet {
  const Wallet({
    required this.debtPiasters,
    required this.limitPiasters,
    required this.isBlocked,
  });

  Wallet.fromJson(Map<String, dynamic> json)
    : debtPiasters = json['debt_piasters'] as int,
      limitPiasters = json['limit_piasters'] as int,
      isBlocked = json['is_blocked'] as bool;

  final int debtPiasters;
  final int limitPiasters;

  /// Whether the debt has reached the limit, which stops new offers.
  final bool isBlocked;
}

enum WalletEntryKind { commission, settlement }

/// One change of the debt. Times are in UTC.
class WalletEntry {
  const WalletEntry({
    required this.id,
    required this.kind,
    required this.amountPiasters,
    required this.createdAt,
  });

  WalletEntry.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      kind = WalletEntryKind.values.byName(json['kind'] as String),
      amountPiasters = json['amount_piasters'] as int,
      createdAt = DateTime.parse(json['created_at'] as String).toUtc();

  final String id;
  final WalletEntryKind kind;

  /// Negative for a settlement.
  final int amountPiasters;
  final DateTime createdAt;
}

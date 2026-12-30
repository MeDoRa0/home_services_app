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

/// What the customer and the provider agree on. Money is in piasters, and the
/// time is in UTC.
class Terms {
  const Terms({
    required this.pricePiasters,
    required this.arrivalAt,
    this.depositPiasters = 0,
  });

  Terms.fromJson(Map<String, dynamic> json)
    : pricePiasters = json['price_piasters'] as int,
      arrivalAt = DateTime.parse(json['arrival_at'] as String).toUtc(),
      depositPiasters = json['deposit_piasters'] as int;

  final int pricePiasters;

  /// When the provider arrives.
  final DateTime arrivalAt;

  /// Part of the price that is paid to the provider in advance, outside the
  /// app. Zero means none.
  final int depositPiasters;

  Map<String, dynamic> toParams() => {
    'p_price_piasters': pricePiasters,
    'p_arrival_at': arrivalAt.toUtc().toIso8601String(),
    'p_deposit_piasters': depositPiasters,
  };
}

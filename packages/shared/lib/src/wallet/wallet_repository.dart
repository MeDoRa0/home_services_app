import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/supabase_request.dart';
import 'wallet.dart';

final walletRepositoryProvider = Provider<WalletRepository>(
  (ref) => SupabaseWalletRepository(Supabase.instance.client),
);

/// The signed-in provider's wallet. Methods throw only `DataFailure`.
abstract interface class WalletRepository {
  Future<Wallet> getWallet();

  /// Newest first.
  Future<List<WalletEntry>> getEntries();

  /// Clears the debt without a payment, because the demo has none.
  Future<void> settleDebtDemo();
}

class SupabaseWalletRepository implements WalletRepository {
  const SupabaseWalletRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Wallet> getWallet() => guardRequest(
    () async =>
        Wallet.fromJson(await _client.rpc<Map<String, dynamic>>('get_wallet')),
  );

  @override
  Future<List<WalletEntry>> getEntries() => guardRequest(() async {
    final rows = await _client
        .from('commission_entries')
        .select('id, kind, amount_piasters, created_at')
        .eq('provider_id', requireUserId(_client))
        .order('created_at')
        .order('id');
    return rows.map(WalletEntry.fromJson).toList();
  });

  @override
  Future<void> settleDebtDemo() =>
      guardRequest(() => _client.rpc<void>('settle_debt_demo'));
}

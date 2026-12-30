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
}

class SupabaseWalletRepository implements WalletRepository {
  const SupabaseWalletRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Wallet> getWallet() => guardRequest(
    () async =>
        Wallet.fromJson(await _client.rpc<Map<String, dynamic>>('get_wallet')),
  );
}

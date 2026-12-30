import '../data/fake_requests.dart';
import 'wallet.dart';
import 'wallet_repository.dart';

/// An in-memory [WalletRepository] for tests.
class FakeWalletRepository with FakeRequests implements WalletRepository {
  Wallet wallet = const Wallet(
    debtPiasters: 0,
    limitPiasters: 5000,
    isBlocked: false,
  );

  @override
  Future<Wallet> getWallet() async {
    await request();
    return wallet;
  }
}

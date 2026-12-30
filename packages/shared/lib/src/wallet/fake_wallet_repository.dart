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

  /// Newest first.
  List<WalletEntry> entries = [];

  @override
  Future<Wallet> getWallet() async {
    await request();
    return wallet;
  }

  @override
  Future<List<WalletEntry>> getEntries() async {
    await request();
    return [...entries];
  }

  @override
  Future<void> settleDebtDemo() async {
    await request();
    final debt = wallet.debtPiasters;
    if (debt <= 0) return;
    entries.insert(
      0,
      WalletEntry(
        id: 'settlement-${entries.length + 1}',
        kind: WalletEntryKind.settlement,
        amountPiasters: -debt,
        createdAt: DateTime.now().toUtc(),
      ),
    );
    wallet = Wallet(
      debtPiasters: 0,
      limitPiasters: wallet.limitPiasters,
      isBlocked: false,
    );
  }
}

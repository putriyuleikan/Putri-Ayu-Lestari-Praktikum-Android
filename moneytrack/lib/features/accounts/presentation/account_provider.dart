import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rxdart/rxdart.dart';

import '../../../core/database/app_database.dart';
import '../../profile/presentation/auth_provider.dart';
import '../../transactions/data/transaction_mapper.dart';
import '../../transactions/data/transaction_repository.dart';
import '../data/account_repository.dart';
import '../domain/balance_calculator.dart';

/// Data account + saldo terkini (sudah dihitung).
class AccountWithBalance {
  final Account account;
  final int balance;
  const AccountWithBalance(this.account, this.balance);
}

/// Stream akun aktif + saldo terkini.
///
/// combineLatest2: saldo dihitung ulang setiap kali akun ATAU transaksi
/// berubah.
final accountsWithBalanceProvider =
StreamProvider.autoDispose<List<AccountWithBalance>>((ref) {
  final workspace = ref.watch(sessionProvider.select((s) => s.activeWorkspace));
  if (workspace == null) {
    return Stream.value(const <AccountWithBalance>[]);
  }

  final accounts =
  ref.read(accountRepositoryProvider).watchActive(workspace.id);
  final transactions =
  ref.read(transactionRepositoryProvider).watchByWorkspace(workspace.id);

  return Rx.combineLatest2(accounts, transactions, (accounts, transactions) {
    final entries = TransactionMapper.toEntries(transactions);
    return [
      for (final a in accounts)
        AccountWithBalance(
          a,
          BalanceCalculator.compute(
            accountId: a.id,
            openingBalance: a.openingBalance,
            entries: entries,
          ),
        ),
    ];
  });
});

/// Daftar akun aktif (tanpa saldo), dipakai di filter transaksi.
final accountsProvider = StreamProvider.autoDispose<List<Account>>((ref) {
  final workspace = ref.watch(sessionProvider.select((s) => s.activeWorkspace));
  if (workspace == null) return Stream.value(const []);
  return ref.read(accountRepositoryProvider).watchActive(workspace.id);
});

/// Total saldo seluruh akun aktif.
final totalBalanceProvider = Provider.autoDispose<int>((ref) {
  final list = ref.watch(accountsWithBalanceProvider).valueOrNull ?? [];
  return list.fold(0, (s, ab) => s + ab.balance);
});
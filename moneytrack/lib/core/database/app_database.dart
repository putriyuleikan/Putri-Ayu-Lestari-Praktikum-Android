import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
// Import tabel
import 'tables/app_profiles.dart';
import 'tables/workspaces.dart';
import 'tables/workspace_members.dart';
import 'tables/accounts.dart';
import 'tables/categories.dart';
import 'tables/tags.dart';
import 'tables/transactions.dart';
import 'tables/transaction_tag_links.dart';
import 'tables/transaction_attachments.dart';
// Bagian yang akan di-generate oleh build_runner.
part 'app_database.g.dart';

/// Database utama MoneyTrack.
@DriftDatabase(tables: [
  AppProfiles,
  Workspaces,
  WorkspaceMembers,
  Accounts,
  Categories,
  Tags,
  Transactions,
  TransactionTagLinks,
  TransactionAttachments,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Konstruktor untuk testing dengan database in-memory.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement('PRAGMA foreign_keys = ON');
      await _createIndexes();
    },
    onUpgrade: (m, from, to) async {
      // User lama (v1) hanya menjalankan blok ini
      if (from < 2) {
        await m.createTable(workspaceMembers);
      }
      // Pertemuan 3: akun, kategori, tag
      if (from < 3) {
        await m.createTable(accounts);
        await m.createTable(categories);
        await m.createTable(tags);
      }
      // v3 -> v4. Kalau from < 3, createTable di atas sudah memuat
      // sort_order, jadi addColumn hanya untuk database v3.
      if (from == 3) {
        await m.addColumn(categories, categories.sortOrder);
      }
      // Pertemuan 4: transaksi (v4 -> v5)
      if (from < 5) {
        await m.createTable(transactions);
        await m.createTable(transactionTagLinks);
        await m.createTable(transactionAttachments);
        await _createIndexes();
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Index sesuai blueprint §9.3.
  /// Query laporan di P7 akan bergantung pada index ini.
  Future<void> _createIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tx_workspace_date '
          'ON transactions(workspace_id, transaction_date DESC)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tx_account_date '
          'ON transactions(account_id, transaction_date DESC)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tx_category '
          'ON transactions(category_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_tx_linked '
          'ON transactions(linked_transaction_id)',
    );
  }
}

/// Koneksi database untuk Android, Windows, dan Web (Chrome).
QueryExecutor _openConnection() {
  return driftDatabase(
    name: 'moneytrack',
    web: DriftWebOptions(
      sqlite3Wasm: Uri.parse('sqlite3.wasm'),
      driftWorker: Uri.parse('drift_worker.js'),
    ),
  );
}
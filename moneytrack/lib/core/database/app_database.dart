import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
// Import tabel
import 'tables/app_profiles.dart';
import 'tables/workspaces.dart';
import 'tables/workspace_members.dart';
import 'tables/accounts.dart';
import 'tables/categories.dart';
import 'tables/tags.dart';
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
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Konstruktor untuk testing dengan database in-memory.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement('PRAGMA foreign_keys = ON');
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
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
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
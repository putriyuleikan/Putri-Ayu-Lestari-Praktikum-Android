import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
// Import tabel
import 'tables/app_profiles.dart';
import 'tables/workspaces.dart';
import 'tables/workspace_members.dart';
// Bagian yang akan di-generate oleh build_runner.
part 'app_database.g.dart';

/// Database utama MoneyTrack.
@DriftDatabase(tables: [AppProfiles, Workspaces, WorkspaceMembers])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Konstruktor untuk testing dengan database in-memory.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 2;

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
          // nanti pertemuan 3: if (from < 3) { ... }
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

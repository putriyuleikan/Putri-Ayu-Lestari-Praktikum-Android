import 'package:drift/drift.dart';

/// Lampiran transaksi (foto struk, bukti transfer, dll.).
///
/// Blueprint §9: id, transaction_id, local_path, mime_type, created_at.
/// File disimpan di direktori privat app — kolom hanya menyimpan path.
class TransactionAttachments extends Table {
  TextColumn get id => text()();
  TextColumn get transactionId => text()();
  TextColumn get localPath => text()();
  TextColumn get mimeType => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

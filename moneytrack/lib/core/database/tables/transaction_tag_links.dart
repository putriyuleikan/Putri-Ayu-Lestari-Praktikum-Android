import 'package:drift/drift.dart';

/// Relasi many-to-many transaksi ↔ tag.
///
/// Primary key gabungan (transactionId, tagId).
/// Cascade delete: jika transaksi di-hard-delete (mestinya tidak pernah
/// dalam praktik karena soft delete), link ikut terhapus.
class TransactionTagLinks extends Table {
  TextColumn get transactionId => text()();
  TextColumn get tagId => text()();

  @override
  Set<Column> get primaryKey => {transactionId, tagId};
}

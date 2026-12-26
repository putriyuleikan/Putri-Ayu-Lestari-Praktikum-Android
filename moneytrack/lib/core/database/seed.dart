// TODO Pertemuan 3: aktifkan lagi setelah tabel categories resmi dibuat
// (tabel sementara Categories sudah dihapus di Pertemuan 2).
//
// import 'package:drift/drift.dart';
// import 'package:uuid/uuid.dart';
// import 'app_database.dart';
//
// /// Data kategori bawaan MoneyTrack.
// const _defaultCategories = <({String name, String type, String icon})>[
//   // Expense (pengeluaran)
//   (name: 'Makan & Minum', type: 'expense', icon: 'restaurant'),
//   (name: 'Transportasi', type: 'expense', icon: 'directions_car'),
//   (name: 'Belanja', type: 'expense', icon: 'shopping_bag'),
//   (name: 'Tagihan', type: 'expense', icon: 'receipt_long'),
//   (name: 'Hiburan', type: 'expense', icon: 'movie'),
//   (name: 'Kesehatan', type: 'expense', icon: 'local_hospital'),
//   (name: 'Pendidikan', type: 'expense', icon: 'school'),
//   (name: 'Lain-lain', type: 'expense', icon: 'more_horiz'),
//   // Income (pemasukan)
//   (name: 'Gaji', type: 'income', icon: 'payments'),
//   (name: 'Bonus', type: 'income', icon: 'redeem'),
//   (name: 'Investasi', type: 'income', icon: 'trending_up'),
//   (name: 'Hadiah', type: 'income', icon: 'card_giftcard'),
//   (name: 'Lain-lain', type: 'income', icon: 'more_horiz'),
// ];
//
// /// Membuat kategori bawaan untuk sebuah workspace.
// /// WAJIB dipanggil di dalam db.transaction(...).
// Future<int> seedDefaultCategories(
//   AppDatabase db,
//   String workspaceId,
// ) async {
//   const uuid = Uuid();
//   for (final cat in _defaultCategories) {
//     await db.into(db.categories).insert(
//           CategoriesCompanion.insert(
//             id: uuid.v4(),
//             workspaceId: workspaceId,
//             name: cat.name,
//             type: cat.type,
//             icon: Value(cat.icon),
//             isSystem: const Value(true),
//           ),
//         );
//   }
//   return _defaultCategories.length;
// }

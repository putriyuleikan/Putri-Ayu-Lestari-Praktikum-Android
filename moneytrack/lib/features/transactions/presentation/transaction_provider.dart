import 'dart:convert';

import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/database/app_database.dart';
import '../../profile/presentation/auth_provider.dart';
import '../data/transaction_repository.dart';
import '../domain/transaction_type.dart';

/// Filter transaksi aktif.
class TransactionFilter {
  final DateTime? from;
  final DateTime? to;
  final String? accountId;
  final String? categoryId;
  final String? type;

  const TransactionFilter({
    this.from,
    this.to,
    this.accountId,
    this.categoryId,
    this.type,
  });

  TransactionFilter copyWith({
    DateTime? from,
    DateTime? to,
    String? accountId,
    String? categoryId,
    String? type,
    bool clearFrom = false,
    bool clearTo = false,
    bool clearAccount = false,
    bool clearCategory = false,
    bool clearType = false,
  }) {
    return TransactionFilter(
      from: clearFrom ? null : (from ?? this.from),
      to: clearTo ? null : (to ?? this.to),
      accountId: clearAccount ? null : (accountId ?? this.accountId),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      type: clearType ? null : (type ?? this.type),
    );
  }

  bool get hasActiveFilter =>
      from != null ||
          to != null ||
          accountId != null ||
          categoryId != null ||
          type != null;

  Map<String, dynamic> toJson() => {
    'from': from?.toIso8601String(),
    'to': to?.toIso8601String(),
    'accountId': accountId,
    'categoryId': categoryId,
    'type': type,
  };

  factory TransactionFilter.fromJson(Map<String, dynamic> json) {
    DateTime? date(String key) =>
        json[key] == null ? null : DateTime.tryParse(json[key] as String);
    return TransactionFilter(
      from: date('from'),
      to: date('to'),
      accountId: json['accountId'] as String?,
      categoryId: json['categoryId'] as String?,
      type: json['type'] as String?,
    );
  }
}

/// Filter disimpan per workspace di SharedPreferences.
class TransactionFilterNotifier extends Notifier<TransactionFilter> {
  String? _workspaceId;

  @override
  TransactionFilter build() {
    _workspaceId = ref.watch(
      sessionProvider.select((s) => s.activeWorkspace?.id),
    );
    _load(_workspaceId);
    return const TransactionFilter();
  }

  String _key(String workspaceId) => 'tx_filter_$workspaceId';

  Future<void> _load(String? workspaceId) async {
    if (workspaceId == null) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(workspaceId));
    if (raw == null || workspaceId != _workspaceId) return;
    state = TransactionFilter.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );
  }

  Future<void> apply(TransactionFilter filter) async {
    state = filter;
    final workspaceId = _workspaceId;
    if (workspaceId == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(workspaceId), jsonEncode(filter.toJson()));
  }
}

final transactionFilterProvider =
NotifierProvider<TransactionFilterNotifier, TransactionFilter>(
  TransactionFilterNotifier.new,
);

final transactionsProvider = StreamProvider.autoDispose<List<Transaction>>((ref) {
  final workspace = ref.watch(sessionProvider.select((s) => s.activeWorkspace));
  final filter = ref.watch(transactionFilterProvider);
  if (workspace == null) return Stream.value(const []);

  return ref.read(transactionRepositoryProvider).watchByWorkspace(
    workspace.id,
    from: filter.from == null ? null : DateUtils.dateOnly(filter.from!),
    // Sampai akhir hari, supaya transaksi di tanggal itu ikut tampil.
    to: filter.to == null
        ? null
        : DateTime(filter.to!.year, filter.to!.month, filter.to!.day,
        23, 59, 59),
    accountId: filter.accountId,
    categoryId: filter.categoryId,
    type: filter.type,
  );
});

/// Untuk summary di atas list.
class TransactionSummary {
  final int totalIncome;
  final int totalExpense;
  final int totalRefund;

  /// Expense bersih = totalExpense - totalRefund.
  int get netExpense => totalExpense - totalRefund;

  const TransactionSummary({
    this.totalIncome = 0,
    this.totalExpense = 0,
    this.totalRefund = 0,
  });

  factory TransactionSummary.from(List<Transaction> list) {
    var inc = 0, exp = 0, ref = 0;
    for (final t in list) {
      switch (t.transactionType) {
        case TransactionType.income:
          inc += t.amount;
          break;
        case TransactionType.expense:
          exp += t.amount;
          break;
        case TransactionType.refund:
          ref += t.amount;
          break;
      // transfer & adjustment tidak masuk summary
      }
    }
    return TransactionSummary(
      totalIncome: inc, totalExpense: exp, totalRefund: ref,
    );
  }
}

final transactionSummaryProvider = Provider.autoDispose<TransactionSummary>((ref) {
  final list = ref.watch(transactionsProvider).valueOrNull ?? [];
  return TransactionSummary.from(list);
});
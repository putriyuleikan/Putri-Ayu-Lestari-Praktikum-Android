import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_router.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/presentation/empty_state.dart';
import '../../accounts/presentation/account_provider.dart';
import '../../categories/presentation/category_provider.dart';
import '../../profile/presentation/auth_provider.dart';
import '../domain/transaction_type.dart';
import 'transaction_provider.dart';
import 'widgets/transaction_tile.dart';

/// Lookup ID -> entity. Stream, supaya akun/kategori baru langsung muncul.
/// Akun yang diarsipkan tetap ikut agar histori tetap punya nama.
final _accountMapProvider =
StreamProvider.autoDispose<Map<String, Account>>((ref) {
  final ws = ref.watch(sessionProvider.select((s) => s.activeWorkspace));
  if (ws == null) return Stream.value(const {});
  final db = ref.read(appDatabaseProvider);
  return (db.select(db.accounts)..where((t) => t.workspaceId.equals(ws.id)))
      .watch()
      .map((rows) => {for (final a in rows) a.id: a});
});

final _categoryMapProvider =
StreamProvider.autoDispose<Map<String, Category>>((ref) {
  final ws = ref.watch(sessionProvider.select((s) => s.activeWorkspace));
  if (ws == null) return Stream.value(const {});
  final db = ref.read(appDatabaseProvider);
  return (db.select(db.categories)..where((t) => t.workspaceId.equals(ws.id)))
      .watch()
      .map((rows) => {for (final c in rows) c.id: c});
});

class TransactionListScreen extends ConsumerWidget {
  const TransactionListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txAsync = ref.watch(transactionsProvider);
    final accounts = ref.watch(_accountMapProvider).valueOrNull ?? const {};
    final categories = ref.watch(_categoryMapProvider).valueOrNull ?? const {};
    final summary = ref.watch(transactionSummaryProvider);
    final filter = ref.watch(transactionFilterProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaksi'),
        actions: [
          IconButton(
            tooltip: 'Filter',
            icon: Badge(
              isLabelVisible: filter.hasActiveFilter,
              child: const Icon(Icons.filter_list),
            ),
            onPressed: () => _openFilterSheet(context, ref),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('${Routes.transactions}/new'),
        icon: const Icon(Icons.add),
        label: const Text('Transaksi'),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: _SummaryCard(summary: summary),
            ),
          ),
          if (filter.hasActiveFilter)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Chip(
                    avatar: const Icon(Icons.filter_alt, size: 16),
                    label: const Text('Filter aktif'),
                    onDeleted: () => ref
                        .read(transactionFilterProvider.notifier)
                        .apply(const TransactionFilter()),
                  ),
                ),
              ),
            ),
          ..._buildList(context, txAsync, accounts, categories),
        ],
      ),
    );
  }

  List<Widget> _buildList(
      BuildContext context,
      AsyncValue<List<Transaction>> txAsync,
      Map<String, Account> accounts,
      Map<String, Category> categories,
      ) {
    if (txAsync.isLoading) {
      return const [
        SliverFillRemaining(
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (txAsync.hasError) {
      return [
        SliverFillRemaining(
          child: Center(child: Text('Error: ${txAsync.error}')),
        ),
      ];
    }

    final list = txAsync.requireValue;

    if (list.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'Belum ada transaksi',
            subtitle: 'Tap tombol di bawah untuk mencatat transaksi pertama.',
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
        sliver: SliverList.separated(
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final t = list[i];
            return TransactionTile(
              transaction: t,
              category: categories[t.categoryId],
              sourceAccount: accounts[t.accountId],
              destinationAccount: accounts[t.destinationAccountId],
              onTap: () => context.push('${Routes.transactions}/${t.id}'),
            );
          },
        ),
      ),
    ];
  }

  void _openFilterSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _FilterSheet(),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final TransactionSummary summary;
  const _SummaryCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: _StatCol(
                label: 'Pemasukan',
                value: summary.totalIncome,
                color: theme.colorScheme.primary,
              ),
            ),
            Container(width: 1, height: 40, color: theme.dividerColor),
            Expanded(
              child: _StatCol(
                label: 'Pengeluaran',
                value: summary.netExpense,
                color: theme.colorScheme.error,
              ),
            ),
            Container(width: 1, height: 40, color: theme.dividerColor),
            Expanded(
              child: _StatCol(
                label: 'Selisih',
                value: summary.totalIncome - summary.netExpense,
                color: summary.totalIncome - summary.netExpense >= 0
                    ? theme.colorScheme.primary
                    : theme.colorScheme.error,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCol extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  const _StatCol({
    required this.label, required this.value, required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 4),
        Text(
          CurrencyFormatter.compact(value),
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: color, fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet();
  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
  late TransactionFilter _f;

  @override
  void initState() {
    super.initState();
    _f = ref.read(transactionFilterProvider);
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsProvider).valueOrNull ?? const [];
    // Daftar kategori mengikuti tipe terpilih. Refund memakai kategori expense.
    final showCategory = _f.type == null ||
        _f.type == TransactionType.income ||
        _f.type == TransactionType.expense ||
        _f.type == TransactionType.refund;
    final categoryType = _f.type == TransactionType.refund
        ? TransactionType.expense
        : _f.type;
    final categories = showCategory
        ? ref.watch(categoriesProvider(categoryType)).valueOrNull ?? const []
        : const <Category>[];

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Filter Transaksi',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 16),
              Text('Tipe',
                  style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: const Text('Semua'),
                    selected: _f.type == null,
                    onSelected: (_) => setState(() => _f =
                        _f.copyWith(clearType: true, clearCategory: true)),
                  ),
                  ...TransactionType.all.map(
                        (t) => FilterChip(
                      label: Text(TransactionType.label(t)),
                      selected: _f.type == t,
                      onSelected: (v) => setState(() => _f = v
                          ? _f.copyWith(type: t, clearCategory: true)
                          : _f.copyWith(
                          clearType: true, clearCategory: true)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String?>(
                key: ValueKey('acc-${_f.accountId}-${accounts.length}'),
                isExpanded: true,
                initialValue: accounts.any((a) => a.id == _f.accountId)
                    ? _f.accountId
                    : null,
                decoration: const InputDecoration(labelText: 'Akun'),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Semua akun'),
                  ),
                  for (final a in accounts)
                    DropdownMenuItem<String?>(
                      value: a.id,
                      child: Text(a.name),
                    ),
                ],
                onChanged: (v) => setState(() => _f = v == null
                    ? _f.copyWith(clearAccount: true)
                    : _f.copyWith(accountId: v)),
              ),
              if (showCategory) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  key: ValueKey(
                      'cat-$categoryType-${_f.categoryId}-${categories.length}'),
                  isExpanded: true,
                  initialValue: categories.any((c) => c.id == _f.categoryId)
                      ? _f.categoryId
                      : null,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Semua kategori'),
                    ),
                    for (final c in categories)
                      DropdownMenuItem<String?>(
                        value: c.id,
                        child: Text(c.name),
                      ),
                  ],
                  onChanged: (v) => setState(() => _f = v == null
                      ? _f.copyWith(clearCategory: true)
                      : _f.copyWith(categoryId: v)),
                ),
              ],
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.calendar_today, size: 18),
                      label: Text(_f.from == null
                          ? 'Dari tanggal'
                          : '${_f.from!.day}/${_f.from!.month}/${_f.from!.year}'),
                      onPressed: () async {
                        final d = await showDatePicker(
                          context: context,
                          initialDate: _f.from ?? DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (d != null) {
                          setState(() => _f = _f.copyWith(from: d));
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.calendar_today, size: 18),
                      label: Text(_f.to == null
                          ? 'Sampai tanggal'
                          : '${_f.to!.day}/${_f.to!.month}/${_f.to!.year}'),
                      onPressed: () async {
                        final d = await showDatePicker(
                          context: context,
                          initialDate: _f.to ?? DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );
                        if (d != null) {
                          setState(() => _f = _f.copyWith(to: d));
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() => _f = const TransactionFilter());
                      },
                      child: const Text('Reset'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        ref.read(transactionFilterProvider.notifier).apply(_f);
                        Navigator.pop(context);
                      },
                      child: const Text('Terapkan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
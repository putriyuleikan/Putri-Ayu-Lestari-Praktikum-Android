import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/rupiah_input_formatter.dart';
import '../../profile/presentation/auth_provider.dart';
import '../data/transaction_repository.dart';
import '../domain/transaction_type.dart';
import 'widgets/account_picker.dart';
import 'widgets/category_picker.dart';
import 'widgets/type_selector.dart';

class TransactionFormScreen extends ConsumerStatefulWidget {
  /// Jika diisi, form ini adalah refund untuk pengeluaran [refundFrom].
  final String? refundFrom;
  const TransactionFormScreen({super.key, this.refundFrom});

  @override
  ConsumerState<TransactionFormScreen> createState() => _State();
}

class _State extends ConsumerState<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController(text: 'Rp 0');
  final _descCtrl = TextEditingController();

  String _type = TransactionType.expense;
  String? _accountId;
  String? _destinationId;
  String? _categoryId;
  DateTime _date = DateTime.now();
  bool _loading = false;
  String? _error;

  /// Arah penyesuaian saldo: true = kurangi.
  bool _minus = false;

  bool get _isRefund => widget.refundFrom != null;

  @override
  void initState() {
    super.initState();
    if (_isRefund) {
      _type = TransactionType.refund;
      _loadRefundSource();
    }
  }

  Future<void> _loadRefundSource() async {
    final original = await ref
        .read(transactionRepositoryProvider)
        .findById(widget.refundFrom!);
    if (original == null || !mounted) return;
    setState(() {
      _accountId = original.accountId;
      _categoryId = original.categoryId;
    });
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  bool get _needsDestination => TransactionType.needsDestination(_type);
  bool get _needsCategory => TransactionType.needsCategory(_type);

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_accountId == null) {
      setState(() => _error = 'Pilih akun');
      return;
    }
    if (_needsDestination && _destinationId == null) {
      setState(() => _error = 'Pilih akun tujuan');
      return;
    }
    if (_needsCategory && _categoryId == null) {
      setState(() => _error = 'Pilih kategori');
      return;
    }

    final amount = CurrencyFormatter.parse(_amountCtrl.text) ?? 0;
    if (amount <= 0) {
      setState(() => _error = 'Nominal harus lebih dari Rp 0');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final ws = ref.read(sessionProvider).activeWorkspace;
      if (ws == null) throw TransactionException('Tidak ada workspace');

      await ref.read(transactionRepositoryProvider).create(
        workspaceId: ws.id,
        accountId: _accountId!,
        destinationAccountId:
        _needsDestination ? _destinationId : null,
        categoryId: _needsCategory ? _categoryId : null,
        type: _type,
        amount: _type == TransactionType.adjustment && _minus
            ? -amount
            : amount,
        date: _date,
        description: _descCtrl.text,
        linkedTransactionId: widget.refundFrom,
      );

      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isRefund ? 'Refund' : 'Transaksi Baru'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (_isRefund)
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Chip(
                    avatar: Icon(Icons.replay, size: 18),
                    label: Text('Refund'),
                  ),
                )
              else
                TypeSelector(
                  selected: _type,
                  onChanged: (t) => setState(() {
                    _type = t;
                    // reset dependent fields
                    if (!_needsDestination) _destinationId = null;
                    _categoryId = null;
                    _error = null;
                  }),
                ),
              const SizedBox(height: 20),

              if (_type == TransactionType.adjustment) ...[
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Tambah (+)')),
                    ButtonSegment(value: true, label: Text('Kurang (-)')),
                  ],
                  selected: {_minus},
                  onSelectionChanged: (v) => setState(() => _minus = v.first),
                ),
                const SizedBox(height: 16),
              ],

              // Amount — paling besar & fokus
              TextFormField(
                controller: _amountCtrl,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [RupiahInputFormatter()],
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                decoration: const InputDecoration(
                  labelText: 'Nominal',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
                validator: (v) {
                  final n = CurrencyFormatter.parse(v ?? '');
                  if (n == null || n <= 0) return 'Nominal wajib diisi';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              AccountPicker(
                label: _needsDestination ? 'Dari Akun' : 'Akun',
                selectedId: _accountId,
                onChanged: (id) => setState(() {
                  _accountId = id;
                  // Jika destination = source, kosongkan destination
                  if (_destinationId == id) _destinationId = null;
                }),
              ),
              const SizedBox(height: 12),

              if (_needsDestination) ...[
                AccountPicker(
                  label: 'Ke Akun',
                  selectedId: _destinationId,
                  excludeId: _accountId,
                  onChanged: (id) => setState(() => _destinationId = id),
                ),
                const SizedBox(height: 12),
              ],

              if (_needsCategory) ...[
                CategoryPicker(
                  label: 'Kategori',
                  type: _type,
                  selectedId: _categoryId,
                  onChanged: (id) => setState(() => _categoryId = id),
                ),
                const SizedBox(height: 12),
              ],

              // Date
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime(2000),
                    lastDate: DateTime(2100),
                  );
                  if (d != null) setState(() => _date = d);
                },
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Tanggal',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  child: Text(
                    '${_date.day}/${_date.month}/${_date.year}',
                  ),
                ),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _descCtrl,
                maxLength: 100,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                  hintText: 'Contoh: Makan siang tim',
                  prefixIcon: Icon(Icons.notes),
                ),
              ),

              if (_error != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 24),
              FilledButton(
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Text('Simpan Transaksi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
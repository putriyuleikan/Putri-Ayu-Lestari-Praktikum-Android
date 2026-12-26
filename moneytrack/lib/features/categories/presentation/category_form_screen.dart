import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../profile/presentation/auth_provider.dart';
import '../data/category_repository.dart';
import '../domain/category_colors.dart';
import '../domain/category_icons.dart';
import '../domain/category_kind.dart';

class CategoryFormScreen extends ConsumerStatefulWidget {
  final String? categoryId;
  final String? initialType;
  const CategoryFormScreen({super.key, this.categoryId, this.initialType});

  @override
  ConsumerState<CategoryFormScreen> createState() => _State();
}

class _State extends ConsumerState<CategoryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();

  String _type = CategoryKind.expense;
  String _icon = 'category';
  int _color = CategoryColors.palette.first.value;
  bool _loading = false;
  bool _initialized = false;

  bool get _isEdit => widget.categoryId != null;

  @override
  void initState() {
    super.initState();
    if (widget.initialType != null) _type = widget.initialType!;
    if (_isEdit) _loadExisting();
  }

  Future<void> _loadExisting() async {
    final existing = await ref
        .read(categoryRepositoryProvider)
        .forWorkspace(
        ref.read(sessionProvider).activeWorkspace?.id ?? '');
    final found = existing.where((c) => c.id == widget.categoryId).firstOrNull;
    if (found == null || !mounted) return;

    setState(() {
      _nameCtrl.text = found.name;
      _type = found.type;
      _icon = found.icon ?? 'category';
      _color = found.color ?? CategoryColors.palette.first.value;
      _initialized = true;
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      final repo = ref.read(categoryRepositoryProvider);
      if (_isEdit) {
        await repo.update(
          id: widget.categoryId!,
          name: _nameCtrl.text,
          icon: _icon,
          color: _color,
        );
      } else {
        final workspace = ref.read(sessionProvider).activeWorkspace;
        if (workspace == null) {
          throw CategoryException('Tidak ada workspace aktif');
        }
        await repo.create(
          workspaceId: workspace.id,
          name: _nameCtrl.text,
          type: _type,
          icon: _icon,
          color: _color,
        );
      }
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _pickIcon() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _IconPicker(selected: _icon, color: Color(_color)),
    );
    if (picked != null && mounted) setState(() => _icon = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Kategori' : 'Kategori Baru'),
      ),
      body: !_initialized && _isEdit
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Preview
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Color(_color).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    CategoryIcons.fromName(_icon),
                    size: 40,
                    color: Color(_color),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _nameCtrl,
                autofocus: !_isEdit,
                textCapitalization: TextCapitalization.words,
                maxLength: 32,
                decoration: const InputDecoration(
                  labelText: 'Nama Kategori',
                  prefixIcon: Icon(Icons.label_outline),
                ),
                validator: (v) =>
                (v?.trim() ?? '').isEmpty ? 'Nama wajib diisi' : null,
              ),
              if (!_isEdit) ...[
                const SizedBox(height: 12),
                Text('Tipe',
                    style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: CategoryKind.expense,
                      label: Text('Pengeluaran'),
                      icon: Icon(Icons.arrow_downward),
                    ),
                    ButtonSegment(
                      value: CategoryKind.income,
                      label: Text('Pemasukan'),
                      icon: Icon(Icons.arrow_upward),
                    ),
                  ],
                  selected: {_type},
                  onSelectionChanged: (s) =>
                      setState(() => _type = s.first),
                ),
              ],
              const SizedBox(height: 20),
              Text('Warna',
                  style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: CategoryColors.palette.map((c) {
                  final selected = c.value == _color;
                  return InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => setState(() => _color = c.value),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: selected
                            ? Border.all(
                            color: Colors.black, width: 2.5)
                            : null,
                      ),
                      child: selected
                          ? const Icon(Icons.check,
                          size: 20, color: Colors.white)
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
                leading: Icon(
                  CategoryIcons.fromName(_icon),
                  color: Color(_color),
                ),
                title: const Text('Ikon'),
                subtitle: Text(_icon),
                trailing: const Icon(Icons.expand_more),
                onTap: _pickIcon,
              ),
              const SizedBox(height: 28),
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
                    : Text(_isEdit ? 'Simpan' : 'Buat Kategori'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconPicker extends StatefulWidget {
  final String selected;
  final Color color;
  const _IconPicker({required this.selected, required this.color});

  @override
  State<_IconPicker> createState() => _IconPickerState();
}

class _IconPickerState extends State<_IconPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final names = CategoryIcons.names
        .where((n) => n.contains(_query.trim().toLowerCase()))
        .toList();

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.6,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Cari ikon, mis. car',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            Expanded(
              child: names.isEmpty
                  ? const Center(child: Text('Ikon tidak ditemukan'))
                  : GridView.extent(
                maxCrossAxisExtent: 72,
                padding: const EdgeInsets.all(16),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                children: [
                  for (final name in names)
                    IconButton(
                      tooltip: name,
                      isSelected: name == widget.selected,
                      color: name == widget.selected
                          ? widget.color
                          : null,
                      icon: Icon(CategoryIcons.fromName(name)),
                      onPressed: () => Navigator.pop(context, name),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../profile/presentation/auth_provider.dart';
import '../data/workspace_repository.dart';

/// Daftar workspace milik satu profil.
/// Dimuat ulang otomatis saat workspace aktif berganti.
final workspacesForProfileProvider = FutureProvider.autoDispose
    .family<List<Workspace>, String>((ref, profileId) {
  ref.watch(sessionProvider.select((s) => s.activeWorkspace?.id));
  return ref.watch(workspaceRepositoryProvider).forProfile(profileId);
});

class WorkspaceSwitcher extends ConsumerWidget {
  const WorkspaceSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final profile = session.activeProfile;
    final active = session.activeWorkspace;

    if (profile == null || active == null) {
      return const SizedBox.shrink();
    }

    final workspacesAsync =
    ref.watch(workspacesForProfileProvider(profile.id));

    return PopupMenuButton<Workspace>(
      tooltip: 'Ganti Workspace',
      icon: const Icon(Icons.swap_horiz),
      onSelected: (ws) {
        ref.read(authStateProvider.notifier).switchWorkspace(ws);
      },
      itemBuilder: (_) {
        final list = workspacesAsync.valueOrNull ?? <Workspace>[active];

        return <PopupMenuEntry<Workspace>>[
          for (final ws in list)
            PopupMenuItem<Workspace>(
              value: ws,
              child: Row(
                children: [
                  Icon(ws.type == 'family'
                      ? Icons.family_restroom
                      : Icons.person),
                  const SizedBox(width: 8),
                  Text(ws.name),
                  if (ws.id == active.id) ...[
                    const Spacer(),
                    const Icon(Icons.check, size: 18),
                  ],
                ],
              ),
            ),
          const PopupMenuDivider(),
          PopupMenuItem<Workspace>(
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => const _AddWorkspaceDialog(),
            ),
            child: const Row(
              children: [
                Icon(Icons.add),
                SizedBox(width: 8),
                Text('Tambah Workspace'),
              ],
            ),
          ),
        ];
      },
    );
  }
}

class _AddWorkspaceDialog extends ConsumerStatefulWidget {
  const _AddWorkspaceDialog();

  @override
  ConsumerState<_AddWorkspaceDialog> createState() =>
      _AddWorkspaceDialogState();
}

class _AddWorkspaceDialogState extends ConsumerState<_AddWorkspaceDialog> {
  final _nameCtrl = TextEditingController();
  String _type = 'personal';
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_nameCtrl.text.trim().length < 2) {
      setState(() => _error = 'Nama minimal 2 karakter');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(authStateProvider.notifier)
          .createWorkspaceAndSelect(name: _nameCtrl.text, type: _type);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah Workspace'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameCtrl,
            autofocus: true,
            maxLength: 32,
            decoration: InputDecoration(
              labelText: 'Nama workspace',
              errorText: _error,
            ),
          ),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'personal', label: Text('Pribadi')),
              ButtonSegment(value: 'family', label: Text('Keluarga')),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() => _type = s.first),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
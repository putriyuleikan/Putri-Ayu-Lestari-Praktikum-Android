import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_router.dart';
import '../../../core/security/biometric_service.dart';
import '../../../core/security/secure_storage.dart';
import 'auth_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(sessionProvider).activeProfile;

    if (profile == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          CircleAvatar(
            radius: 40,
            child: Text(
              profile.displayName.characters.first.toUpperCase(),
              style: const TextStyle(fontSize: 28),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              profile.displayName,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 32),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.account_balance_wallet_outlined),
            title: const Text('Akun Keuangan'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.accounts),
          ),
          ListTile(
            leading: const Icon(Icons.category_outlined),
            title: const Text('Kategori'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.categories),
          ),
          ListTile(
            leading: const Icon(Icons.label_outline),
            title: const Text('Tag'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(Routes.tags),
          ),
          _BiometricTile(profileId: profile.id),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: const Text('Keluar'),
            subtitle: const Text('Kunci aplikasi, masuk lagi dengan PIN'),
            onTap: () => ref.read(authStateProvider.notifier).lock(),
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text(
              'Keluar & Lupakan Profil',
              style: TextStyle(color: Colors.red),
            ),
            subtitle: const Text('Kembali ke halaman Welcome'),
            onTap: () => _confirmForget(context, ref),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmForget(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Lupakan profil?'),
        content: const Text(
          'Anda akan kembali ke halaman Welcome. Data tidak dihapus, '
              'tapi profil ini tidak bisa dipilih lagi dari aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Lupakan'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authStateProvider.notifier).logoutAndForget();
    }
  }
}

class _BiometricTile extends ConsumerWidget {
  final String profileId;

  const _BiometricTile({required this.profileId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<bool>(
      future: ref.read(secureStorageProvider).isBiometricEnabled(profileId),
      builder: (context, snap) {
        final enabled = snap.data ?? false;
        return SwitchListTile(
          secondary: const Icon(Icons.fingerprint),
          title: const Text('Biometrik'),
          subtitle: const Text('Buka dengan sidik jari / Face ID'),
          value: enabled,
          onChanged: snap.connectionState == ConnectionState.done
              ? (v) async {
            final bio = ref.read(biometricServiceProvider);
            if (!await bio.isAvailable()) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Biometrik tidak tersedia di device'),
                  ),
                );
              }
              return;
            }
            if (v) {
              final ok = await bio.authenticate(
                reason: 'Konfirmasi aktifkan biometrik',
              );
              if (!ok) return;
            }
            await ref
                .read(secureStorageProvider)
                .setBiometricEnabled(profileId, v);
            if (context.mounted) {
              (context as Element).markNeedsBuild();
            }
          }
              : null,
        );
      },
    );
  }
}
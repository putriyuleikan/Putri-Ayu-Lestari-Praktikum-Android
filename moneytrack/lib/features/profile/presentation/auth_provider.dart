import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/security/secure_storage.dart';
import '../../workspace/data/workspace_repository.dart';
import '../data/profile_repository.dart';
import 'auth_state.dart';
import 'package:flutter/foundation.dart';
import '../../../core/database/database_provider.dart';

/// State yang dipegang session.
///
/// `activeProfile` = profil yang sedang login (null jika belum).
/// `activeWorkspace` = workspace terpilih (null jika belum pilih).
class SessionState {
  final AppProfile? activeProfile;
  final Workspace? activeWorkspace;

  const SessionState({this.activeProfile, this.activeWorkspace});

  SessionState copyWith({
    AppProfile? activeProfile,
    Workspace? activeWorkspace,
    bool clearProfile = false,
    bool clearWorkspace = false,
  }) {
    return SessionState(
      activeProfile:
      clearProfile ? null : (activeProfile ?? this.activeProfile),
      activeWorkspace:
      clearWorkspace ? null : (activeWorkspace ?? this.activeWorkspace),
    );
  }
}

final sessionProvider =
NotifierProvider<SessionNotifier, SessionState>(SessionNotifier.new);

class SessionNotifier extends Notifier<SessionState> {
  @override
  SessionState build() => const SessionState();

  void setProfile(AppProfile? profile) {
    state = state.copyWith(
      activeProfile: profile,
      clearProfile: profile == null,
      clearWorkspace: true, // reset workspace saat ganti profil
    );
  }

  void setWorkspace(Workspace workspace) {
    state = state.copyWith(activeWorkspace: workspace);
  }

  void logout() {
    state = const SessionState();
  }
}

/// Auth state komputasi dari session + bootstrap.
///
/// Ini yang dibaca router untuk redirect.
final authStateProvider = AsyncNotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

class AuthNotifier extends AsyncNotifier<AuthState> {
  @override
  Future<AuthState> build() async {
    // Watch session — setiap kali session berubah, state recompute
    final session = ref.watch(sessionProvider);

    // Kasus 1: session sudah punya profile & workspace → Ready
    if (session.activeProfile != null && session.activeWorkspace != null) {
      return AuthReady(session.activeProfile!, session.activeWorkspace!);
    }

    // Kasus 2: session punya profile, belum workspace → NeedsWorkspace
    if (session.activeProfile != null) {
      return AuthNeedsWorkspace(session.activeProfile!);
    }

    // Kasus 3: belum login. Cek storage & DB.
    final storage = ref.read(secureStorageProvider);
    final profileRepo = ref.read(profileRepositoryProvider);

    final savedId = await storage.readActiveProfileId();
    if (savedId == null) return const AuthNeedsOnboarding();

    final profile = await profileRepo.findById(savedId);
    if (profile == null) {
      // Profile hilang (DB di-reset, tapi storage belum) → paksa onboarding ulang
      await storage.clearActiveProfileId();
      return const AuthNeedsOnboarding();
    }

    return AuthNeedsPin(profile);
  }

  /// Dipanggil setelah PIN sukses diverifikasi.
  Future<void> unlockWithProfile(AppProfile profile) async {
    // SEMENTARA: cek PIN di DB (hapus setelah screenshot)
    final db = ref.read(appDatabaseProvider);
    final profiles = await db.select(db.appProfiles).get();
    for (final p in profiles) {
      debugPrint('Profile: ${p.displayName}');
      debugPrint('  pin_hash: ${p.pinHash}');
      debugPrint('  pin_salt: ${p.pinSalt}');
    }

    final session = ref.read(sessionProvider.notifier);
    final wsRepo = ref.read(workspaceRepositoryProvider);

    // Ambil workspace DULU, baru ubah session.
    final workspaces = await wsRepo.forProfile(profile.id);

    session.setProfile(profile);
    if (workspaces.isNotEmpty) {
      session.setWorkspace(workspaces.first);
    }
    // Kalau kosong → state otomatis NeedsWorkspace
  }

  /// Buat profil + langsung login.
  Future<AppProfile> createProfileAndLogin({
    required String displayName,
    required String pin,
  }) async {
    final repo = ref.read(profileRepositoryProvider);
    final profile = await repo.createProfile(
      displayName: displayName,
      pin: pin,
    );

    // Simpan ID ke secure storage → auto-fill saat app dibuka lagi
    await ref.read(secureStorageProvider).saveActiveProfileId(profile.id);

    ref.read(sessionProvider.notifier).setProfile(profile);
    return profile;
  }

  /// Buat workspace + set sebagai aktif.
  Future<Workspace> createWorkspaceAndSelect({
    required String name,
    required String type,
  }) async {
    final profile = ref.read(sessionProvider).activeProfile;
    if (profile == null) throw StateError('Tidak ada profil aktif');

    final repo = ref.read(workspaceRepositoryProvider);
    final ws = await repo.createWorkspace(
      name: name,
      type: type,
      ownerProfileId: profile.id,
    );

    ref.read(sessionProvider.notifier).setWorkspace(ws);
    return ws;
  }

  /// Switch workspace tanpa logout.
  Future<void> switchWorkspace(Workspace workspace) async {
    ref.read(sessionProvider.notifier).setWorkspace(workspace);
  }

  /// Lock kembali — user harus PIN ulang.
  void lock() {
    final profile = ref.read(sessionProvider).activeProfile;
    ref.read(sessionProvider.notifier).logout();
    // Setelah logout, authStateProvider recompute → AuthNeedsPin atau Onboarding
    // (tergantung apakah profile disimpan di storage)
    if (profile != null) {
      // profile tetap ada di DB & storage → user bisa unlock lagi
    }
  }

  /// Logout penuh — hapus active profile dari storage.
  Future<void> logoutAndForget() async {
    final session = ref.read(sessionProvider.notifier);

    // Hapus dari storage DULU, baru kosongkan session.
    await ref.read(secureStorageProvider).clearActiveProfileId();
    session.logout();
  }
}
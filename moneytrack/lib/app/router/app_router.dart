import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/accounts/presentation/account_form_screen.dart';
import '../../features/accounts/presentation/account_list_screen.dart';
import '../../features/categories/presentation/category_form_screen.dart';
import '../../features/categories/presentation/category_list_screen.dart';
import '../../features/categories/presentation/tag_management_screen.dart';
import '../../features/dashboard/presentation/placeholder_screen.dart';
import '../../features/onboarding/presentation/welcome_screen.dart';
import '../../features/onboarding/presentation/create_profile_screen.dart';
import '../../features/onboarding/presentation/pin_setup_screen.dart';
import '../../features/onboarding/presentation/pin_unlock_screen.dart';
import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/profile/presentation/auth_provider.dart';
import '../../features/profile/presentation/auth_state.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/transactions/presentation/transaction_detail_screen.dart';
import '../../features/transactions/presentation/transaction_form_screen.dart';
import '../../features/transactions/presentation/transaction_list_screen.dart';
import '../../features/workspace/presentation/create_workspace_screen.dart';

// ============================================================
// ROUTES
// ============================================================

class Routes {
  Routes._();

  static const String splash = '/';
  static const String welcome = '/welcome';
  static const String createProfile = '/profile/create';
  static const String pinSetup = '/pin-setup';
  static const String pinUnlock = '/pin-unlock';
  static const String createWorkspace = '/workspace/create';

  static const String home = '/home';
  static const String transactions = '/transactions';
  static const String budget = '/budget';
  static const String reports = '/reports';
  static const String profile = '/profile';

  static const String accounts = '/accounts';
  static const String accountNew = '/accounts/new';
  static const String categories = '/categories';
  static const String tags = '/tags';
}

// ============================================================
// MAIN APP ROUTES
// ============================================================

const _mainAppRoutes = <String>[
  Routes.home,
  Routes.transactions,
  Routes.budget,
  Routes.reports,
  Routes.profile,
  Routes.accounts,
  Routes.categories,
  Routes.tags,
];

// ============================================================
// ROUTER PROVIDER
// ============================================================

final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);

  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: Routes.splash,
    refreshListenable: refreshNotifier,

    // ========================================================
    // AUTH GATE / REDIRECT
    // ========================================================

    redirect: (context, state) {
      final authAsync = ref.read(authStateProvider);
      final location = state.matchedLocation;

      // Bootstrap masih berjalan.
      if (authAsync.isLoading) {
        return location == Routes.splash ? null : Routes.splash;
      }

      // Terjadi kesalahan saat memeriksa autentikasi.
      if (authAsync.hasError) {
        return location == Routes.splash ? null : Routes.splash;
      }

      final auth = authAsync.requireValue;

      return switch (auth) {
      // ----------------------------------------------------
      // AUTH LOADING
      // ----------------------------------------------------

        AuthLoading() => Routes.splash,

      // ----------------------------------------------------
      // BELUM MEMILIKI PROFIL
      // ----------------------------------------------------

        AuthNeedsOnboarding() => _allowed(
          location,
          [
            Routes.welcome,
            Routes.createProfile,
            Routes.pinSetup,
          ],
        )
            ? null
            : Routes.welcome,

      // ----------------------------------------------------
      // MEMBUTUHKAN PIN
      // ----------------------------------------------------

        AuthNeedsPin() => _allowed(
          location,
          [
            Routes.pinUnlock,
          ],
        )
            ? null
            : Routes.pinUnlock,

      // ----------------------------------------------------
      // MEMBUTUHKAN WORKSPACE
      // ----------------------------------------------------

        AuthNeedsWorkspace() => _allowed(
          location,
          [
            Routes.createWorkspace,
          ],
        )
            ? null
            : Routes.createWorkspace,

      // ----------------------------------------------------
      // SUDAH TERAUTENTIKASI
      // ----------------------------------------------------

      // Sub-halaman (mis. /accounts/new) juga harus diizinkan.
        AuthReady() => _mainAppRoutes
            .any((r) => location == r || location.startsWith('$r/'))
            ? null
            : Routes.home,
      };
    },

    // ========================================================
    // ROUTE CONFIGURATION
    // ========================================================

    routes: [
      // SPLASH
      GoRoute(
        path: Routes.splash,
        builder: (_, __) => const SplashScreen(),
      ),

      // WELCOME
      GoRoute(
        path: Routes.welcome,
        builder: (_, __) => const WelcomeScreen(),
      ),

      // CREATE PROFILE
      GoRoute(
        path: Routes.createProfile,
        builder: (_, __) => const CreateProfileScreen(),
      ),

      // PIN SETUP
      GoRoute(
        path: Routes.pinSetup,
        builder: (_, state) => PinSetupScreen(
          displayName: state.uri.queryParameters['name'] ?? '',
        ),
      ),

      // PIN UNLOCK
      GoRoute(
        path: Routes.pinUnlock,
        builder: (_, __) => const PinUnlockScreen(),
      ),

      // CREATE WORKSPACE
      GoRoute(
        path: Routes.createWorkspace,
        builder: (_, __) => const CreateWorkspaceScreen(),
      ),

      // AKUN KEUANGAN
      GoRoute(
        path: Routes.accounts,
        builder: (_, __) => const AccountListScreen(),
        routes: [
          GoRoute(
            path: 'new',
            builder: (_, __) => const AccountFormScreen(),
          ),
          GoRoute(
            path: ':id/edit',
            builder: (_, state) =>
                AccountFormScreen(accountId: state.pathParameters['id']),
          ),
        ],
      ),

      // KATEGORI
      GoRoute(
        path: Routes.categories,
        builder: (_, __) => const CategoryListScreen(),
        routes: [
          GoRoute(
            path: 'new',
            builder: (_, state) => CategoryFormScreen(
              initialType: state.uri.queryParameters['type'],
            ),
          ),
          GoRoute(
            path: ':id/edit',
            builder: (_, state) =>
                CategoryFormScreen(categoryId: state.pathParameters['id']),
          ),
        ],
      ),

      // TAG
      GoRoute(
        path: Routes.tags,
        builder: (_, __) => const TagManagementScreen(),
      ),

      // ======================================================
      // MAIN APPLICATION
      // ======================================================

      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(
            navigationShell: navigationShell,
          );
        },
        branches: [
          // HOME
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.home,
                builder: (_, __) => const PlaceholderScreen(
                  title: 'Home',
                  icon: Icons.home,
                ),
              ),
            ],
          ),

          // TRANSACTIONS
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.transactions,
                builder: (_, __) => const TransactionListScreen(),
                routes: [
                  // 'new' harus di atas ':id'
                  GoRoute(
                    path: 'new',
                    builder: (_, state) => TransactionFormScreen(
                      refundFrom: state.uri.queryParameters['refundFrom'],
                    ),
                  ),
                  GoRoute(
                    path: ':id',
                    builder: (_, state) => TransactionDetailScreen(
                      id: state.pathParameters['id']!,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // BUDGET
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.budget,
                builder: (_, __) => const PlaceholderScreen(
                  title: 'Anggaran',
                  icon: Icons.pie_chart,
                ),
              ),
            ],
          ),

          // REPORTS
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.reports,
                builder: (_, __) => const PlaceholderScreen(
                  title: 'Laporan',
                  icon: Icons.bar_chart,
                ),
              ),
            ],
          ),

          // PROFILE
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.profile,
                builder: (_, __) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

// ============================================================
// ROUTE HELPER
// ============================================================

bool _allowed(String location, List<String> allowed) {
  return allowed.contains(location);
}

// ============================================================
// RIVERPOD ROUTER REFRESH LISTENER
// ============================================================

/// Menghubungkan perubahan Auth State dengan GoRouter.
///
/// Ketika status autentikasi berubah, GoRouter akan
/// menjalankan ulang fungsi redirect.
class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen(
      authStateProvider,
          (_, __) => notifyListeners(),
    );
  }
}

// ============================================================
// APP SHELL
// ============================================================

class AppShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const AppShell({
    super.key,
    required this.navigationShell,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Transaksi',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart),
            label: 'Anggaran',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Laporan',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
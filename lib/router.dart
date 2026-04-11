import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'providers/auth_provider.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/account_screen.dart';
import 'screens/inbox_screen.dart';
import 'screens/transactions_screen.dart';
import 'screens/spot_trading_screen.dart';
import 'screens/kyc_screen.dart';
import 'screens/documents_screen.dart';
import 'screens/terms_screen.dart';
import 'screens/treasury/treasury_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

/// A ChangeNotifier that forwards Riverpod state changes to GoRouter.
class _AuthListenable extends ChangeNotifier {
  _AuthListenable(Ref ref) {
    ref.listen<AuthState>(authProvider, (_, __) => notifyListeners());
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final listenable = _AuthListenable(ref);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/login',
    refreshListenable: listenable,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final isLoggedIn = auth.isAuthenticated;
      final location = state.uri.toString();

      // If not logged in, redirect to /login (unless already there)
      if (!isLoggedIn && location != '/login') return '/login';

      // If logged in and landing on /login, go to home
      if (isLoggedIn && location == '/login') return '/account';

      // Permission guards for restricted routes
      if (isLoggedIn) {
        if (!auth.canAccessTreasury && location.startsWith('/treasury')) {
          return '/account';
        }
        if (!auth.canAccessConvert && location == '/spot-trading') {
          return '/account';
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/account',
        builder: (context, state) => const AccountScreen(),
      ),
      GoRoute(
        path: '/inbox',
        builder: (context, state) => const InboxScreen(),
      ),
      GoRoute(
        path: '/transactions',
        builder: (context, state) => const TransactionsScreen(),
      ),
      GoRoute(
        path: '/spot-trading',
        builder: (context, state) => const SpotTradingScreen(),
      ),
      GoRoute(
        path: '/kyc',
        builder: (context, state) => const KycScreen(),
      ),
      GoRoute(
        path: '/documents',
        builder: (context, state) => const DocumentsScreen(),
      ),
      GoRoute(
        path: '/treasury',
        builder: (context, state) => const TreasuryScreen(),
      ),
      GoRoute(
        path: '/terms',
        builder: (context, state) => const TermsScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: const Color(0xFF0D1117),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.white38, size: 48),
            const SizedBox(height: 12),
            Text(
              'Page not found',
              style: const TextStyle(color: Colors.white54, fontSize: 16),
            ),
          ],
        ),
      ),
    ),
  );
});

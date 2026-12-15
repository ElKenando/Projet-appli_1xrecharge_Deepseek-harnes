import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/contact/presentation/contact_screen.dart';
import '../features/referral/presentation/referral_screen.dart';
import '../features/games/presentation/games_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/promotions/presentation/promotions_screen.dart';
import '../features/coupons/presentation/coupons_screen.dart';
import '../features/business/presentation/business_screen.dart';
import '../features/history/presentation/history_screen.dart';
import '../features/transactions/presentation/deposit_screen.dart';
import '../features/transactions/presentation/withdraw_screen.dart';
import '../features/transactions/presentation/receipt_screen.dart';
import '../features/notifications/presentation/notifications_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      ShellRoute(
        builder: (context, state, child) => MainScaffold(child: child),
        routes: [
          GoRoute(path: '/', builder: (_, __) => const HomeScreen()),
          GoRoute(path: '/contact', builder: (_, __) => const ContactScreen()),
          GoRoute(path: '/business', builder: (_, __) => const BusinessScreen()),
          GoRoute(path: '/promotions', builder: (_, __) => const PromotionsScreen()),
          GoRoute(path: '/coupons', builder: (_, __) => const CouponsScreen()),
          GoRoute(path: '/history', builder: (_, __) => const HistoryScreen()),
          GoRoute(path: '/referral', builder: (_, __) => const ReferralScreen()),
          GoRoute(path: '/games', builder: (_, __) => const GamesScreen()),
          GoRoute(path: '/notifications', builder: (_, __) => const NotificationsScreen()),
        ],
      ),
      GoRoute(path: '/deposit', builder: (_, __) => const DepositScreen()),
      GoRoute(path: '/withdraw', builder: (_, __) => const WithdrawScreen()),
      GoRoute(path: '/receipt', builder: (_, __) => const ReceiptScreen()),
    ],
  );
});

class MainScaffold extends ConsumerWidget {
  final Widget child;
  const MainScaffold({required this.child, super.key});

  static const _tabs = [
    _Tab(Icons.home, 'Accueil', '/'),
    _Tab(Icons.chat_bubble_outline, 'Contactez-nous', '/contact'),
    _Tab(Icons.person_outline, 'Mon compte', '/business'),
  ];

  static int _selectedIndex(String location) {
    if (location.startsWith('/contact')) return 1;
    if (location.startsWith('/business')) return 2;
    return 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).matchedLocation;
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex(location),
        onDestinationSelected: (i) => context.go(_tabs[i].route),
        destinations: _tabs.map((t) => NavigationDestination(icon: Icon(t.icon), label: t.label)).toList(),
      ),
    );
  }
}

class _Tab {
  final IconData icon;
  final String label;
  final String route;
  const _Tab(this.icon, this.label, this.route);
}

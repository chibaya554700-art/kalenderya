import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'core/theme.dart';
import 'models/models.dart';
import 'services/app_repository.dart';
import 'views/screens/auth_screens.dart';
import 'views/screens/browse_screens.dart';
import 'views/screens/order_screens.dart';
import 'views/screens/seller_screens.dart';
import 'views/screens/special_screens.dart';

class CustomerShell extends StatelessWidget {
  const CustomerShell({super.key, required this.child});
  final Widget child;

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    if (location.startsWith('/browse')) return 1;
    if (location.startsWith('/orders')) return 2;
    if (location.startsWith('/profile')) return 3;
    return 0;
  }

  void _onTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/home');
        break;
      case 1:
        context.go('/browse');
        break;
      case 2:
        context.go('/orders');
        break;
      case 3:
        context.go('/profile');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = _currentIndex(context);

    return Scaffold(
      extendBody: true,
      body: child,
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(24, 0, 24, 12),
          height: 64,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(32),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1A1B1635),
                blurRadius: 18,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _NavItem(
                icon: Icons.home_outlined,
                activeIcon: Icons.home,
                label: 'Home',
                selected: currentIndex == 0,
                onTap: () => _onTap(context, 0),
              ),
              _NavItem(
                icon: Icons.search_outlined,
                activeIcon: Icons.search,
                label: 'Browse',
                selected: currentIndex == 1,
                onTap: () => _onTap(context, 1),
              ),
              _NavItem(
                icon: Icons.receipt_long_outlined,
                activeIcon: Icons.receipt_long,
                label: 'Orders',
                selected: currentIndex == 2,
                onTap: () => _onTap(context, 2),
              ),
              _NavItem(
                icon: Icons.person_outline,
                activeIcon: Icons.person,
                label: 'Profile',
                selected: currentIndex == 3,
                onTap: () => _onTap(context, 3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SellerShell extends StatelessWidget {
  const SellerShell({super.key, required this.child});
  final Widget child;

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    if (location.startsWith('/seller/menu')) return 1;
    if (location.startsWith('/seller/orders')) return 2;
    if (location.startsWith('/seller/store')) return 3;
    return 0;
  }

  void _onTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/seller');
        break;
      case 1:
        context.go('/seller/menu');
        break;
      case 2:
        context.go('/seller/orders');
        break;
      case 3:
        context.go('/seller/store');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = _currentIndex(context);

    return Scaffold(
      extendBody: true,
      body: child,
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(24, 0, 24, 12),
          height: 64,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(32),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1A1B1635),
                blurRadius: 18,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _NavItem(
                icon: Icons.grid_view_outlined,
                activeIcon: Icons.grid_view,
                label: 'Dashboard',
                selected: currentIndex == 0,
                onTap: () => _onTap(context, 0),
              ),
              _NavItem(
                icon: Icons.restaurant_menu_outlined,
                activeIcon: Icons.restaurant_menu,
                label: 'Menu',
                selected: currentIndex == 1,
                onTap: () => _onTap(context, 1),
              ),
              _NavItem(
                icon: Icons.receipt_long_outlined,
                activeIcon: Icons.receipt_long,
                label: 'Orders',
                selected: currentIndex == 2,
                onTap: () => _onTap(context, 2),
              ),
              _NavItem(
                icon: Icons.storefront_outlined,
                activeIcon: Icons.storefront,
                label: 'Store',
                selected: currentIndex == 3,
                onTap: () => _onTap(context, 3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.ube : AppColors.muted;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(selected ? activeIcon : icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);
final GlobalKey<NavigatorState> _customerShellKey = GlobalKey<NavigatorState>(
  debugLabel: 'customerShell',
);
final GlobalKey<NavigatorState> _sellerShellKey = GlobalKey<NavigatorState>(
  debugLabel: 'sellerShell',
);

GoRouter buildAppRouter(AppRepository repo) => GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/splash',
  refreshListenable: repo,
  redirect: (context, state) {
    final path = state.uri.path;
    final publicRoute = const [
      '/splash',
      '/welcome',
      '/signup',
      '/login',
      '/forgot',
    ].contains(path);

    if (!repo.authStateReady) return null;
    if (!repo.isSignedIn) return publicRoute ? null : '/login';
    if (!repo.userProfileReady) return path == '/splash' ? null : '/splash';

    final user = repo.user;
    final seller = user.role == AccountRole.seller;
    // Keep the existing splash and welcome flow available even when an
    // account is already signed in. Login then routes to that account's shell.
    if (publicRoute) return null;
    if (path == '/notifications') return null;

    final customerRoute = const [
      '/home',
      '/browse',
      '/orders',
      '/profile',
      '/store',
      '/item',
      '/cart',
      '/checkout',
      '/payment',
      '/placed',
      '/track',
      '/report',
    ].any((prefix) => path == prefix || path.startsWith('$prefix/'));
    final sellerRoute = path == '/open-store' || path.startsWith('/seller');

    if (seller) {
      if (user.storeId == null) {
        return path == '/open-store' ? null : '/open-store';
      }
      if (path == '/open-store') return '/seller';
      if (customerRoute) return '/seller';
    } else if (sellerRoute) {
      return '/home';
    }
    return null;
  },
  routes: [
    // 01 Splash
    GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
    // 02 Welcome
    GoRoute(
      path: '/welcome',
      builder: (context, state) => const WelcomeScreen(),
    ),
    // 03 Sign up
    GoRoute(path: '/signup', builder: (context, state) => const SignUpScreen()),
    // 04 Log in
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    // 05 Forgot password
    GoRoute(
      path: '/forgot',
      builder: (context, state) => const ForgotPasswordScreen(),
    ),

    // Customer Shell (Screens 06, 07, 14, 17)
    ShellRoute(
      navigatorKey: _customerShellKey,
      builder: (context, state, child) => CustomerShell(child: child),
      routes: [
        GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
        GoRoute(
          path: '/browse',
          builder: (context, state) => const BrowseScreen(),
        ),
        GoRoute(
          path: '/orders',
          builder: (context, state) => const MyOrdersScreen(),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const ProfileScreen(),
        ),
      ],
    ),

    // Customer Sub-routes
    GoRoute(
      path: '/store/:storeId',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) =>
          StoreMenuScreen(storeId: state.pathParameters['storeId']!),
    ),
    GoRoute(
      path: '/item/:storeId/:itemId',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => ItemDetailScreen(
        storeId: state.pathParameters['storeId']!,
        itemId: state.pathParameters['itemId']!,
      ),
    ),
    GoRoute(
      path: '/cart',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const CartScreen(),
    ),
    GoRoute(
      path: '/checkout',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const CheckoutScreen(),
    ),
    GoRoute(
      path: '/payment/:orderId',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) =>
          PaymentScreen(orderId: state.pathParameters['orderId']!),
    ),
    GoRoute(
      path: '/placed/:orderId',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) =>
          ReservationPlacedScreen(orderId: state.pathParameters['orderId']!),
    ),
    GoRoute(
      path: '/track/:orderId',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) =>
          OrderTrackingScreen(orderId: state.pathParameters['orderId']!),
    ),
    GoRoute(
      path: '/notifications',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const NotificationsScreen(),
    ),

    // Seller Shell (Screens 19, 20, 22, 24)
    ShellRoute(
      navigatorKey: _sellerShellKey,
      builder: (context, state, child) => SellerShell(child: child),
      routes: [
        GoRoute(
          path: '/seller',
          builder: (context, state) => const SellerHomeScreen(),
        ),
        GoRoute(
          path: '/seller/menu',
          builder: (context, state) => const SellerMenuScreen(),
        ),
        GoRoute(
          path: '/seller/orders',
          builder: (context, state) => const SellerOrdersScreen(),
        ),
        GoRoute(
          path: '/seller/store',
          builder: (context, state) => const StoreSettingsScreen(),
        ),
      ],
    ),

    // Seller Sub-routes
    GoRoute(
      path: '/open-store',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const OpenStoreScreen(),
    ),
    GoRoute(
      path: '/seller/item',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) =>
          AddEditItemScreen(itemId: state.uri.queryParameters['id']),
    ),
    GoRoute(
      path: '/seller/order/:orderId',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) =>
          SellerOrderDetailScreen(orderId: state.pathParameters['orderId']!),
    ),

    // Special routes (Screens 25, 29)
    GoRoute(
      path: '/report/:storeId',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) =>
          ReportStoreScreen(storeId: state.pathParameters['storeId']!),
    ),
    GoRoute(
      path: '/offline',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const OfflineScreen(),
    ),
  ],
);

import '../../features/suppliers/screens/suppliers_screen.dart';
import '../../features/products/screens/stock_screen.dart';

import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/models/user.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/landing/screens/splash_screen.dart';
import '../../features/landing/screens/onboarding_screen.dart';
import '../../features/landing/screens/welcome_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/shopkeeper/screens/shopkeeper_home_screen.dart';
import '../../features/shopkeeper/screens/shopkeeper_shell.dart';
import '../../features/sales/ledger_screen.dart';
import '../../features/sales/performance_screen.dart';
import '../../features/sales/checkout_screen.dart';
import '../../features/shopkeeper/screens/more_screen.dart';
import '../../features/customer/screens/customer_home_screen.dart';
import '../../features/admin/screens/admin_home_screen.dart';
import '../../features/shop/screens/shop_setup_screen.dart';
import '../../features/shop/screens/shop_profile_screen.dart';
import '../../features/shop/screens/edit_shop_profile_screen.dart';
import '../../features/categories/screens/categories_screen.dart';

import '../../features/customers/customer_routes.dart';
import '../../features/brands/screens/brands_screen.dart';
import '../../features/brands/screens/brand_detail_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/splash',
    redirect: (context, state) {
      final path = state.uri.path;
      if (path != '/splash' &&
          ref.read(authProvider).status == AuthStatus.unknown) {
        return '/splash';
      }
      final user = ref.read(authProvider).user;
      if (user?.role == Role.owner && !user!.profileCompleted) {
        return path == '/shop/setup' ? null : '/shop/setup';
      }
      if (path == '/shop/setup') return user?.role.path ?? '/welcome';
      if (path.startsWith('/shop/')) {
        return user?.role == Role.owner ? null : user?.role.path ?? '/welcome';
      }
      if (path == '/shopkeeper' || path.startsWith('/shopkeeper/')) {
        return user?.role == Role.owner ? null : user?.role.path ?? '/welcome';
      }
      if (user != null) return path == user.role.path ? null : user.role.path;
      if (Role.values.any((r) => path == r.path)) return '/welcome';
      return null;
    },
    routes: [
      GoRoute(
        path: '/shop/setup',
        builder: (context, state) => const ShopSetupScreen(),
      ),
      GoRoute(
        path: '/shop/profile',
        builder: (context, state) => const ShopProfileScreen(),
      ),
      GoRoute(
        path: '/shop/edit',
        builder: (context, state) => const EditShopProfileScreen(),
      ),
      GoRoute(
        path: '/shop/suppliers',
        builder: (context, state) => const SuppliersScreen(),
      ),
      customerRoutes,
      GoRoute(
        path: '/shop/performance',
        builder: (_, _) => const PerformanceScreen(),
      ),
      GoRoute(
        path: '/shop/checkout',
        builder: (_, _) => const CheckoutScreen(),
      ),
      GoRoute(
        path: '/shop/credit',
        builder: (_, _) => const CheckoutScreen(credit: true),
      ),
      GoRoute(
        path: '/shop/ledger/:id',
        builder: (_, s) =>
            LedgerScreen(credit: true, customerId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/shop/receipt/:id',
        builder: (_, s) => ReceiptScreen(s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/shop/brands',
        builder: (context, state) => const BrandsScreen(),
        routes: [
          GoRoute(
            path: ':id',
            builder: (context, state) =>
                BrandDetailScreen(state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: '/shop/categories',
        builder: (context, state) => const CategoriesScreen(),
      ),
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => ShopkeeperShell(shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/shopkeeper',
                builder: (context, state) => const ShopkeeperHomeScreen(),
              ),
            ],
          ),
          for (final name in ['Sales', 'Stock', 'Udhaar'])
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/shopkeeper/${name.toLowerCase()}',
                  builder: (context, state) => name == 'Stock'
                      ? const StockScreen()
                      : LedgerScreen(credit: name == 'Udhaar'),
                ),
              ],
            ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/shopkeeper/more',
                builder: (context, state) => const MoreScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/customer',
        builder: (context, state) => const CustomerHomeScreen(),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminHomeScreen(),
      ),
    ],
  );
  ref.listen(authProvider, (prev, next) {
    // A different signed-in owner must never inherit a previous owner's open form.
    if (prev?.user != null &&
        next.user != null &&
        prev?.user?.id != next.user?.id) {
      router.go(next.user!.role.path);
      return;
    }
    if (prev?.status == AuthStatus.unknown || prev?.status == next.status) {
      return;
    }
    router.go(next.user?.role.path ?? '/welcome');
  });
  ref.onDispose(router.dispose);
  return router;
});

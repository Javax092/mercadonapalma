import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/presentation/login_page.dart';
import '../features/auth/presentation/onboarding_page.dart';
import '../features/auth/presentation/register_company_page.dart';
import '../features/dashboard/presentation/dashboard_page.dart';
import '../features/products/presentation/product_form_page.dart';
import '../features/products/presentation/products_page.dart';
import '../features/reports/presentation/reports_page.dart';
import '../features/settings/presentation/settings_page.dart';
import '../features/stock_movements/presentation/stock_page.dart';
import '../shared/providers/auth_providers.dart';
import '../shared/widgets/app_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.watch(authControllerProvider);

  return GoRouter(
    initialLocation: '/dashboard',
    redirect: (context, state) {
      final loggedIn = auth.user != null;
      final hasCompany = auth.user?.companyId?.isNotEmpty == true;
      final publicRoute = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';
      final onboardingRoute = state.matchedLocation == '/onboarding';

      if (!loggedIn && !publicRoute) return '/login';
      if (loggedIn && !hasCompany && !onboardingRoute) return '/onboarding';
      if (loggedIn && hasCompany && onboardingRoute) return '/dashboard';
      if (loggedIn && publicRoute) return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      GoRoute(
        path: '/register',
        builder: (_, __) => const RegisterCompanyPage(),
      ),
      GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingPage()),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            builder: (_, __) => const DashboardPage(),
          ),
          GoRoute(path: '/products', builder: (_, __) => const ProductsPage()),
          GoRoute(
            path: '/products/new',
            builder: (_, __) => const ProductFormPage(),
          ),
          GoRoute(
            path: '/products/:id',
            builder: (_, state) => ProductFormPage(
              productId: state.pathParameters['id'],
            ),
          ),
          GoRoute(
            path: '/stock',
            builder: (_, state) => StockPage(
              initialProductId: state.uri.queryParameters['product'],
              initialType: state.uri.queryParameters['type'],
            ),
          ),
          GoRoute(path: '/reports', builder: (_, __) => const ReportsPage()),
          GoRoute(path: '/settings', builder: (_, __) => const SettingsPage()),
        ],
      ),
    ],
  );
});

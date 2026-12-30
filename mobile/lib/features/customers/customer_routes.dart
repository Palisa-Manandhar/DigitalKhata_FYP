import 'package:go_router/go_router.dart';

import 'screens/customer_detail_screen.dart';
import 'screens/customer_form_screen.dart';
import 'screens/customers_screen.dart';

final customerRoutes = GoRoute(
  path: CustomersScreen.path,
  builder: (context, state) => const CustomersScreen(),
  routes: [
    GoRoute(
      path: 'new',
      builder: (context, state) => const CustomerFormScreen(),
    ),
    GoRoute(
      path: ':id',
      builder: (context, state) =>
          CustomerDetailScreen(state.pathParameters['id']!),
      routes: [
        GoRoute(
          path: 'edit',
          builder: (context, state) =>
              CustomerFormScreen(id: state.pathParameters['id']!),
        ),
      ],
    ),
  ],
);

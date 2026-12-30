import '../../inventory/providers/inventory_provider.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/dashboard_repository.dart';
import '../data/inventory_dashboard_repository.dart';
import '../models/dashboard_data.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>(
  (ref) => InventoryDashboardRepository(ref.watch(inventoryRepositoryProvider)),
);
final dashboardProvider = FutureProvider.autoDispose<DashboardData>(
  (ref) => ref.watch(dashboardRepositoryProvider).load(),
  // Display Try again immediately instead of retrying in the background.
  retry: (count, error) => null,
);

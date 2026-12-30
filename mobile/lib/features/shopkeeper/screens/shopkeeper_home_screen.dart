import '../../../core/api/api_exception.dart';
import '../../auth/models/user.dart';

import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/dashboard_data.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/home_header.dart';
import '../widgets/today_sales_block.dart';
import '../widgets/home_actions.dart';
import '../widgets/summary_note.dart';
import '../widgets/section_header.dart';
import '../widgets/collect_list.dart';
import '../widgets/restock_list.dart';
import '../widgets/week_sales_chart.dart';
import '../widgets/recent_sales_list.dart';

class ShopkeeperHomeScreen extends ConsumerWidget {
  const ShopkeeperHomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    if (user == null || user.role != Role.owner || !user.profileCompleted) {
      return const SizedBox.shrink();
    }
    final result = ref.watch(dashboardProvider);
    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: RefreshIndicator(
            color: teal,
            onRefresh: () async {
              try {
                final reload = ref.refresh(dashboardProvider.future);
                await reload;
              } catch (_) {
                /* The provider renders its error state. */
              }
            },
            child: SingleChildScrollView(
              key: const PageStorageKey('shop-home'),
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 16, 26),
                    child: HomeHeader(user),
                  ),
                  result.when(
                    loading: () => const _Loading(),
                    error: (error, stack) => Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        spacing: 16,
                        children: [
                          Text(switch (error) {
                            ApiException(rejected: true) => 'Your session is no longer valid. Please log in again.',
                            ApiException(status: null) => 'Cannot reach the server. Check your connection and try again.',
                            ApiException(status: 404) =>
                              'Shop not found. Please check your shop profile.',
                            ApiException() => 'The server could not load your shop summary. Please try again.',
                            _ => 'We couldn’t load your shop summary. Please try again.',
                          }),
                          FilledButton(
                            onPressed: () => ref.invalidate(dashboardProvider),
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    ),
                    data: (data) => _Dashboard(data),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard(this.data);
  final DashboardData data;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TodaySalesBlock(data),
            const SizedBox(height: 20),
            const HomeActions(),
            const SizedBox(height: 24),
            SummaryNote(data),
          ],
        ),
      ),
      SectionHeader(
        'Call these first',
        'All udhaar',
        count: data.collect.length,
      ),
      CollectList(data.collect),
      const SectionHeader('Order before it runs out', 'Stock'),
      RestockList(data.restock),
      const SectionHeader('This week', 'Reports'),
      WeekSalesChart(data),
      const SectionHeader('Earlier today', 'All sales'),
      RecentSalesList(data.recent),
      const Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 30),
        child: Text(
          'Suggestions are only advice. You decide who to call and what to order.',
          style: TextStyle(fontSize: 12, color: light, height: 1.5),
        ),
      ),
    ],
  );
}

class _Loading extends StatelessWidget {
  const _Loading();
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading shop summary',
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          for (final (width, height) in const [
            (0.3, 16),
            (0.6, 42),
            (0.9, 14),
            (1.0, 56),
            (1.0, 46),
            (1.0, 96),
            (0.5, 20),
            (1.0, 66),
            (1.0, 66),
            (1.0, 66),
          ])
            FractionallySizedBox(
              widthFactor: width,
              child: Container(
                height: height.toDouble(),
                decoration: BoxDecoration(
                  color: divider,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

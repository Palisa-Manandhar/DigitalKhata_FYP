import 'package:digital_khata/core/api/api_exception.dart';
import 'package:digital_khata/features/inventory/data/inventory_repository.dart';
import 'package:digital_khata/features/inventory/providers/inventory_provider.dart';
import 'package:digital_khata/features/shopkeeper/data/inventory_dashboard_repository.dart';

import 'fake_products.dart';

import 'package:digital_khata/features/sales/sales.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:digital_khata/app.dart';
import 'package:digital_khata/core/theme/app_theme.dart';
import 'package:digital_khata/core/utils/money_format.dart';
import 'package:digital_khata/core/utils/nepali_date.dart';
import 'package:digital_khata/features/auth/providers/auth_provider.dart';
import 'package:digital_khata/features/auth/models/user.dart';
import 'package:digital_khata/features/shopkeeper/data/dashboard_repository.dart';
import 'package:digital_khata/features/shopkeeper/models/dashboard_data.dart';
import 'package:digital_khata/features/shopkeeper/providers/dashboard_provider.dart';
import 'package:digital_khata/features/shopkeeper/widgets/summary_note.dart';
import 'package:digital_khata/features/shopkeeper/widgets/week_sales_chart.dart';

import 'auth_test.dart' show FakeRepo;

class Stub implements DashboardRepository {
  Stub({this.fail = false, this.data = const DashboardData()});
  final DashboardData data;
  bool fail;
  int calls = 0;
  @override
  Future<DashboardData> load() async {
    calls++;
    if (fail) throw const ApiException('Failure', status: 500);
    return data;
  }
}

Future<void> openShop(
  WidgetTester tester, {
  Stub? stub,
  InventoryRepository? inventory,
  double scale = 1,
}) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  SharedPreferences.setMockInitialValues({'onboardingSeen': true});
  await tester.runAsync(() async {
    await GoogleFonts.pendingFonts([appTheme.textTheme]);
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fakeStock,
        bookProvider.overrideWith(
          (ref) async => (shop: 'Test', bills: <Bill>[]),
        ),
        if (inventory == null)
          fakeInventory
        else
          inventoryRepositoryProvider.overrideWithValue(inventory),
        emptyCategories,
        repositoryProvider.overrideWithValue(FakeRepo(Role.owner)),
        if (stub != null) dashboardRepositoryProvider.overrideWithValue(stub),
      ],
      child: const DigitalKhata(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pumpAndSettle();
}

class EmptyInventory extends FakeInventory {
  @override
  Future<List<LowGroup>> low([Map<String, String> filters = const {}]) async =>
      [];
}

class SwitchRepo extends FakeRepo {
  SwitchRepo() : super(Role.owner);
  @override
  Future<User> authenticate(String action, Map<String, String> data) async =>
      User.fromJson({
        'role': 'OWNER',
        'fullName': 'Second',
        'id': '2',
        'phone': '9800000000',
        'status': 'ACTIVE',
        'store': {'name': 'Second', 'profileCompleted': true},
      });
}

void main() {
  testWidgets('New owner sees zero totals and empty inventory after restore', (
    tester,
  ) async {
    await openShop(tester, inventory: EmptyInventory());
    expect(find.text('Rs. 0', findRichText: true), findsOneWidget);
    expect(
      find.text('0 transactions · 0 customers', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Stock looks fine.'), findsOneWidget);
    expect(find.text('No sales yet today.'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });
  test('Logout and login discard the first shop inventory', () async {
    final container = ProviderContainer.test(
      overrides: [
        repositoryProvider.overrideWithValue(SwitchRepo()),
        inventoryRepositoryProvider.overrideWith(
          (ref) => ref.watch(authProvider).user?.id == '1'
              ? FakeInventory()
              : EmptyInventory(),
        ),
      ],
    );
    final controller = container.read(authProvider.notifier);
    await controller.restore();
    final subscription = container.listen(dashboardProvider, (_, _) {});
    expect((await container.read(dashboardProvider.future)).lowStock, 8);
    await controller.logout();
    await controller.login({});
    final next = await container.read(dashboardProvider.future);
    expect(next.restock, isEmpty);
    expect(next.lowStock, 0);
    subscription.close();
  });
  test('Real inventory loads without financial samples', () async {
    final data = await InventoryDashboardRepository(FakeInventory()).load();
    expect(
      [data.today, data.bills, data.customers, data.owed, data.weekTotal],
      [0, 0, 0, 0, 0],
    );
    expect(data.recent, isEmpty);
    expect(data.collect, isEmpty);
    expect(data.restock.length, 3);
  });
  test('Greeting uses the Nepal calendar day at midnight', () {
    expect(nepaliDate(DateTime.utc(2026, 12, 18, 18, 15)), 'Sat, 4 Poush');
    expect(nepaliDate(DateTime.utc(2026, 12, 18, 18, 14)), 'Fri, 3 Poush');
  });
  testWidgets('Missing customer numbers never open a dialer', (tester) async {
    await openShop(
      tester,
      stub: Stub(
        data: const DashboardData(
          collect: [CollectItem('Bikash Shrestha', 14, 1245000)],
        ),
      ),
    );
    final call = find.byTooltip('Call Bikash Shrestha');
    await tester.ensureVisible(call);
    await tester.pumpAndSettle();
    await tester.tap(call);
    await tester.pumpAndSettle();
    expect(
      find.text('No phone number saved for Bikash Shrestha'),
      findsOneWidget,
    );
  });
  test('Formats integer paisa with Nepali grouping', () {
    expect(formatMoney(2450000), 'Rs. 24,500');
    expect(formatMoney(14280000), 'Rs. 1,42,800');
    expect(formatMoney(0), 'Rs. 0');
    expect(formatMoney(125), 'Rs. 1.25');
  });
  testWidgets('Best follows highest value, not weekday', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: WeekSalesChart(
            DashboardData(
              week: [
                DaySales('Sun', 400),
                DaySales('Mon', 700),
                DaySales('Today', 100),
              ],
            ),
          ),
        ),
      ),
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('day-Mon')),
        matching: find.text('Best'),
      ),
      findsOneWidget,
    );
    expect(find.text('Rs. 12'), findsOneWidget);
  });
  for (final scale in [1.0, 2.0]) {
    testWidgets('Inventory dashboard sections and summary at scale $scale', (
      tester,
    ) async {
      await openShop(tester, scale: scale);
      for (final text in [
        'Test Store',
        'Sold today',
        'New sale',
        'Payment',
        'Stock in',
        'No one is late. Nice work.',
        'Order before it runs out',
        'Amul Butter 500g',
        'Order 12',
        'This week',
        'No sales yet this week.',
        'Earlier today',
        'No sales yet today.',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      final note = tester.widget<Text>(
        find.descendant(
          of: find.byType(SummaryNote),
          matching: find.byType(Text),
        ),
      );
      expect(
        note.textSpan!.toPlainText().replaceAll('\u00a0', ' '),
        'People owe you Rs. 0 in total. 8 items are running low.',
      );
      expect(find.byTooltip('Call Bikash Shrestha'), findsNothing);
      await tester.ensureVisible(find.text('No sales yet today.'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('Retry, empty sections and pull to refresh', (tester) async {
    final stub = Stub(fail: true);
    await openShop(tester, stub: stub);
    expect(find.textContaining('server could not load'), findsOneWidget);
    expect(find.text('Stock looks fine.'), findsNothing);
    stub.fail = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    for (final line in [
      'No one is late. Nice work.',
      'Stock looks fine.',
      'No sales yet this week.',
      'No sales yet today.',
    ]) {
      expect(find.text(line), findsOneWidget);
    }
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, 400),
    );
    await tester.pumpAndSettle();
    expect(stub.calls, 3);
  });
  testWidgets('Five tabs retain the home scroll position', (tester) async {
    await openShop(tester);
    await tester.ensureVisible(find.text('No sales yet today.'));
    await tester.pumpAndSettle();
    final y = tester.getTopLeft(find.text('No sales yet today.')).dy;
    for (final tab in ['Sales', 'Stock', 'Udhaar', 'More', 'Home']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      if (tab == 'More') {
        expect(find.text('Log out'), findsOneWidget);
      } else if (tab == 'Stock') {
        expect(find.text('Add product'), findsOneWidget);
      } else if (tab != 'Home') {
        expect(
          find.text(tab == 'Sales' ? 'New sale' : 'New credit').hitTestable(),
          findsOneWidget,
        );
      }
    }
    expect(
      tester.getTopLeft(find.text('No sales yet today.')).dy,
      closeTo(y, 1),
    );
  });
}

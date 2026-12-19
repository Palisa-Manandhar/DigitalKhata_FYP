import 'fake_products.dart';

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
  Stub({this.fail = false});
  bool fail;
  int calls = 0;
  @override
  Future<DashboardData> load() async {
    calls++;
    if (fail) throw Exception('offline');
    return const DashboardData();
  }
}

Future<void> openShop(
  WidgetTester tester, {
  Stub? stub,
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
        fakeInventory,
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

void main() {
  test('Greeting uses the Nepal calendar day at midnight', () {
    expect(nepaliDate(DateTime.utc(2026, 12, 18, 18, 15)), 'Sat, 4 Poush');
    expect(nepaliDate(DateTime.utc(2026, 12, 18, 18, 14)), 'Fri, 3 Poush');
  });
  testWidgets('Missing customer numbers never open a dialer', (tester) async {
    await openShop(tester);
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
    testWidgets('Sample dashboard sections and summary at scale $scale', (
      tester,
    ) async {
      await openShop(tester, scale: scale);
      for (final text in [
        'Test Store',
        'Sold today',
        'New sale',
        'Payment',
        'Stock in',
        'Nabin Adhikari',
        'Order before it runs out',
        'Amul Butter 500g',
        'Order 12',
        'This week',
        'Best',
        'Rs. 1,73,800',
        'Earlier today',
        'Sunita Thapa',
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
        'People owe you Rs. 1,42,800 in total. Rs. 18,200 of it is late, mostly from 3 customers. 8 items are running low.',
      );
      expect(find.byTooltip('Call Bikash Shrestha'), findsOneWidget);
      await tester.ensureVisible(find.text('Sunita Thapa'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('Retry, empty sections and pull to refresh', (tester) async {
    final stub = Stub(fail: true);
    await openShop(tester, stub: stub);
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
    await tester.ensureVisible(find.text('Sunita Thapa'));
    await tester.pumpAndSettle();
    final y = tester.getTopLeft(find.text('Sunita Thapa')).dy;
    for (final tab in ['Sales', 'Stock', 'Udhaar', 'More', 'Home']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      if (tab == 'More') {
        expect(find.text('Log out'), findsOneWidget);
      } else if (tab == 'Stock') {
        expect(find.text('Add product'), findsOneWidget);
      } else if (tab != 'Home') {
        expect(find.text('Coming soon'), findsOneWidget);
      }
    }
    expect(tester.getTopLeft(find.text('Sunita Thapa')).dy, closeTo(y, 1));
  });
}

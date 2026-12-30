import 'package:digital_khata/features/sales/checkout_screen.dart';
import 'package:digital_khata/features/sales/sales.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_products.dart';

void main() {
  test('Credit stays in the ledger after settlement and is overdue only after its Nepal due date', () {
    Bill bill(int balance) => Bill({
      'id': 'invoice',
      'totalPaisa': 200,
      'balancePaisa': balance,
      'customer': {
        'id': 'buyer',
        'fullName': 'Buyer',
        'phone': '9800000000',
        'isActive': true,
      },
      'dueDate': '2026-12-28',
      'createdAt': '2026-12-27T18:15:00Z',
      'items': [],
      'payments': [],
    });
    final open = bill(150), closed = bill(0);
    expect(open.time, DateTime.utc(2026, 12, 28));
    expect(open.status(open.time), 'Upcoming');
    expect(open.status(DateTime.utc(2026, 12, 29)), 'Overdue');
    expect(closed.status(open.time), 'Settled');
    expect(closed.paymentLabel, 'Credit · Settled');
    expect(open.paymentLabel, 'Credit');
    final ledger = [open, closed].byCustomer['buyer']!;
    expect(ledger.outstanding, 150);
    expect(ledger.revenue, 400);
  });
  testWidgets(
    'Cash checkout limits stock, calculates change and removes items',
    (tester) async {
      tester.view.physicalSize = const Size(380, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            catalogProvider.overrideWith((ref) async => [bottle(2)]),
          ],
          child: const MaterialApp(home: CheckoutScreen()),
        ),
      );
      Future<void> tap(Finder f) async {
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Add product'));
      await tap(find.text('Oil'));
      await tap(find.byIcon(Icons.add).first);
      await tap(find.byIcon(Icons.add).first);
      expect(find.text('Total  Rs. 640'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).last, '700');
      await tester.pumpAndSettle();
      expect(find.text('Change  Rs. 60'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, '1100');
      await tester.pumpAndSettle();
      expect(find.text('Check cart items'), findsOneWidget);
      expect(find.textContaining('Change  '), findsNothing);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Complete sale'),
            )
            .onPressed,
        isNull,
      );
      await tester.enterText(find.byType(TextFormField).first, '2');
      await tester.pumpAndSettle();
      expect(find.text('Change  Rs. 60'), findsOneWidget);
      await tap(find.byTooltip('Remove'));
      expect(find.textContaining('Change  '), findsNothing);
      expect(find.text('Total  Rs. 0'), findsOneWidget);
    },
  );
}

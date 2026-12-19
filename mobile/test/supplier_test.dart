import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:digital_khata/features/suppliers/data/supplier_repository.dart';
import 'package:digital_khata/features/suppliers/models/supplier.dart';
import 'package:digital_khata/features/suppliers/providers/supplier_list_provider.dart';
import 'package:digital_khata/features/suppliers/screens/suppliers_screen.dart';
import 'package:digital_khata/features/suppliers/screens/supplier_form_screen.dart';
import 'package:digital_khata/features/suppliers/widgets/lead_time_field.dart';

class FakeSuppliers extends Fake implements SupplierRepository {
  String query = '';
  Map<String, dynamic>? saved;
  @override
  Future<SuppliersPage> list(
    String search, {
    String status = 'ACTIVE',
    int page = 1,
  }) async {
    query = search;
    final items = [
      if (search == 'rice')
        Supplier.fromJson({
          'id': 'a',
          'name': 'Rice House',
          'phone': '9800000101',
          'isActive': true,
          'defaultLeadTimeDays': 2,
          'productCount': 3,
        }),
    ];
    return (items: items, total: items.length);
  }

  @override
  Future<void> save(String? id, Map<String, dynamic> data) async {
    saved = data;
  }
}

void main() {
  testWidgets('lead time supports same day, week and steppers within bounds', (
    t,
  ) async {
    int n = 2;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, set) =>
                LeadTimeField(n, (v) => set(() => n = v)),
          ),
        ),
      ),
    );
    await t.tap(find.text('Same day'));
    await t.pump();
    expect(n, 0);
    expect(
      t.widget<IconButton>(find.byType(IconButton).first).onPressed,
      isNull,
    );
    await t.tap(find.text('1 week'));
    await t.pump();
    expect(n, 7);
    await t.tap(find.byIcon(Icons.remove));
    await t.pump();
    expect(n, 6);
    await t.tap(find.byIcon(Icons.add));
    await t.pump();
    expect(n, 7);
  });
  testWidgets('invalid name, phone, and PAN prevent supplier save', (t) async {
    final repo = FakeSuppliers();
    await t.pumpWidget(
      ProviderScope(
        overrides: [supplierRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: SupplierFormScreen()),
      ),
    );
    final fields = find.byType(TextFormField);
    await t.enterText(fields.at(2), '9612345678');
    await t.enterText(fields.at(5), '123');
    await t.tap(find.text('Save supplier'));
    await t.pumpAndSettle();
    expect(find.textContaining('at least 2'), findsOneWidget);
    expect(find.textContaining('Nepali mobile'), findsOneWidget);
    expect(find.text('Enter 9 digits'), findsOneWidget);
    expect(repo.saved, isNull);
    expect(nepaliPhone.hasMatch('014123456'), isTrue);
    expect(nepaliPhone.hasMatch('9712345678'), isTrue);
  });
  testWidgets('empty supplier list and search with fake repository', (t) async {
    final repo = FakeSuppliers();
    await t.pumpWidget(
      ProviderScope(
        overrides: [supplierRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(home: SuppliersScreen()),
      ),
    );
    await t.pumpAndSettle();
    expect(
      find.text('No suppliers yet. Add the wholesalers you buy from.'),
      findsOneWidget,
    );
    await t.enterText(find.byType(TextField), 'rice');
    await t.pump(const Duration(milliseconds: 410));
    await t.pumpAndSettle();
    expect(repo.query, 'rice');
    expect(find.text('Rice House'), findsOneWidget);
    expect(
      find.text('Usually delivers in 2 days · 3 products'),
      findsOneWidget,
    );
  });
}

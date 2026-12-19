import 'fake_products.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:digital_khata/app.dart';
import 'package:digital_khata/core/theme/app_theme.dart';
import 'package:digital_khata/core/router/app_router.dart';
import 'package:digital_khata/features/auth/providers/auth_provider.dart';
import 'package:digital_khata/features/auth/models/user.dart';
import 'package:digital_khata/features/shop/models/shop_profile.dart';
import 'package:digital_khata/features/shop/providers/shop_provider.dart';
import 'package:digital_khata/features/categories/models/category.dart';
import 'package:digital_khata/features/categories/data/category_repository.dart';
import 'package:digital_khata/features/categories/providers/category_provider.dart';

import 'auth_test.dart' show FakeRepo;

class Owner extends FakeRepo {
  Owner() : super(Role.owner);
  @override
  Future<User?> restore() async => (await super.restore())!.withStore({
    'name': 'Test shop',
    'profileCompleted': false,
  });
}

class Categories implements CategoryRepository {
  final rows = <Category>[];
  @override
  Future<List<Category>> list() async => List.of(rows);
  @override
  Future<void> defaults() async {}
  @override
  Future<void> save(String name, {String? id}) async {
    rows.removeWhere((row) => row.id == id);
    rows.add(Category('a', name, 0));
  }

  @override
  Future<void> delete(String id) async {
    rows.removeWhere((row) => row.id == id);
  }
}

Future<void> start(
  WidgetTester t, {
  bool setup = true,
  double scale = 1,
}) async {
  t.view.physicalSize = const Size(360, 640);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  SharedPreferences.setMockInitialValues({'onboardingSeen': true});
  await t.runAsync(() async {
    await GoogleFonts.pendingFonts([appTheme.textTheme]);
  });
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        fakeStock,
        fakeInventory,
        repositoryProvider.overrideWithValue(
          setup ? Owner() : FakeRepo(Role.owner),
        ),
        shopProvider.overrideWith(
          (ref) async => ShopProfile.fromJson({
            'name': 'Test shop',
            'streetAddress': 'Patan',
            'shopType': 'KIRANA',
          }),
        ),
        categoryRepositoryProvider.overrideWithValue(Categories()),
      ],
      child: const DigitalKhata(),
    ),
  );
  await t.pumpAndSettle();
  await t.pump(const Duration(seconds: 2));
  await t.pumpAndSettle();
  await t.pump(const Duration(milliseconds: 500));
  await t.pumpAndSettle();
}

Future<void> tap(WidgetTester t, String title) async {
  final target = find.text(title).last;
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

void main() {
  test(
    'District search covers 77 distinct districts',
    () => expect(districts.toSet(), hasLength(77)),
  );
  testWidgets('Incomplete owner cannot bypass setup', (t) async {
    await start(t);
    expect(find.text('Set up your shop'), findsOneWidget);
    final router = ProviderScope.containerOf(
      t.element(find.byType(DigitalKhata)),
    ).read(routerProvider);
    router.go('/shopkeeper/stock');
    await t.pumpAndSettle();
    expect(router.state.uri.path, '/shop/setup');
    expect(find.text('Test shop'), findsOneWidget);
    expect(
      t.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      true,
    );
  });
  testWidgets('Validate phone, ward and PAN with large text', (t) async {
    await start(t, scale: 2);
    for (final k in ['phone', 'wardNo', 'panNumber']) {
      await t.enterText(find.byKey(ValueKey(k)), '99');
    }
    await tap(t, 'Save and continue');
    for (final label in [
      'Enter a Nepali mobile or landline number',
      'Enter a ward from 1 to 35',
      'Enter exactly 9 digits',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(t.takeException(), isNull);
  });
  testWidgets('Empty category list supports add, rename and delete', (t) async {
    await start(t, setup: false);
    await tap(t, 'More');
    await tap(t, 'Categories');
    expect(find.text('No categories yet'), findsOneWidget);
    await tap(t, '+ Add category');
    await t.enterText(find.byType(TextField), 'Tea');
    await tap(t, 'Save');
    expect(find.text('0 products'), findsOneWidget);
    await tap(t, 'Tea');
    await t.enterText(find.byType(TextField), 'Coffee');
    await tap(t, 'Save');
    await tap(t, 'Coffee');
    await tap(t, 'Delete');
    await tap(t, 'Delete');
    expect(find.text('No categories yet'), findsOneWidget);
  });
  testWidgets('Back warns before losing edits', (t) async {
    await start(t, setup: false);
    await tap(t, 'More');
    await tap(t, 'Shop profile');
    await tap(t, 'Edit');
    await t.enterText(find.byKey(const ValueKey('name')), 'Changed');
    await t.pump();
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tap(t, 'Keep editing');
    expect(find.text('Changed'), findsOneWidget);
  });
}

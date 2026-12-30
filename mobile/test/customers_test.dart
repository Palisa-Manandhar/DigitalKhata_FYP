import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:digital_khata/core/api/api_exception.dart';
import 'package:digital_khata/features/customers/data/customer_repository.dart';
import 'package:digital_khata/features/customers/models/customer.dart';
import 'package:digital_khata/features/customers/models/customer_input.dart';
import 'package:digital_khata/features/customers/providers/customer_provider.dart';
import 'package:digital_khata/features/customers/customer_routes.dart';
import 'package:digital_khata/features/auth/providers/auth_provider.dart';
import 'package:digital_khata/features/auth/models/user.dart';
import 'package:digital_khata/features/auth/data/auth_repository.dart';
import 'package:digital_khata/core/api/api_client.dart';
import 'package:digital_khata/features/customers/screens/customers_screen.dart';

class Sessions extends AuthController {
  AuthState owner(String id) => AuthState(
    AuthStatus.loggedIn,
    User.fromJson({
      'id': id,
      'role': 'OWNER',
      'fullName': 'Store Owner',
      'phone': '9800000010',
      'status': 'ACTIVE',
      'profileCompleted': true,
    }),
  );
  @override
  AuthState build() => owner('one');
  void switchOwner() => state = owner('two');
}

class TestApi extends Fake implements ApiClient {
  String name = 'First store';
  int requests = 0;
  @override
  Future<Map<String, dynamic>> request(
    String path, {
    Map<String, dynamic>? body,
    String? method,
  }) async {
    requests++;
    return {
      'items': [
        {'id': 'a', 'fullName': name, 'phone': '9800000001', 'isActive': true},
      ],
      'total': 1,
      'activeCount': 1,
    };
  }
}

class TestAuth extends Fake implements AuthRepository {
  @override
  final TestApi api = TestApi();
}

class Directory extends Fake implements CustomerRepository {
  final rows = <String, Customer>{};
  final queries = <CustomerQuery>[];
  Completer<void>? pending;
  bool fail = false, duplicate = false;
  int saves = 0, changes = 0;
  @override
  Future<CustomerPage> list(CustomerQuery query) async {
    queries.add(query);
    if (pending != null) await pending!.future;
    if (fail) throw const ApiException('Offline');
    final items = rows.values
        .where(
          (c) =>
              c.active == (query.status == 'ACTIVE') &&
              (c.fullName.contains(query.search) ||
                  c.phone.contains(query.search)),
        )
        .toList();
    return (
      items: items.skip((query.page - 1) * 20).take(20).toList(),
      total: items.length,
      activeCount: rows.values.where((c) => c.active).length,
    );
  }

  @override
  Future<Customer> detail(String id) async => rows[id]!;
  @override
  Future<Customer> save(Map<String, String?> fields, {String? id}) async {
    saves++;
    if (duplicate) {
      throw const ApiException(
        'Already saved',
        status: 409,
        fields: {'phone': 'Phone already saved'},
      );
    }
    if (pending != null) await pending!.future;
    final key = id ?? 'new';
    return rows[key] = Customer(
      id: key,
      fullName: fields['fullName']!,
      phone: fields['phone']!,
      active: rows[key]?.active ?? true,
      createdAt: DateTime(2026, 12, 25),
      address: fields['address'],
      email: fields['email'],
      notes: fields['notes'],
    );
  }

  @override
  Future<void> setArchived(String id, bool archive) async {
    changes++;
    final old = rows[id]!;
    rows[id] = Customer(
      id: id,
      fullName: old.fullName,
      phone: old.phone,
      active: !archive,
      createdAt: old.createdAt,
    );
  }
}

Future<void> mount(WidgetTester t, Directory repo) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = const Size(360, 640);
  addTearDown(t.view.reset);
  final router = GoRouter(
    initialLocation: CustomersScreen.path,
    routes: [customerRoutes],
  );
  addTearDown(router.dispose);
  await t.pumpWidget(
    ProviderScope(
      overrides: [customerRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await t.pump();
}

Future<void> tap(WidgetTester t, String text) async {
  final target = find.text(text).last;
  await Scrollable.ensureVisible(t.element(target), alignment: .5);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

Directory populated() {
  final repo = Directory();
  repo.rows['ram'] = Customer(
    id: 'ram',
    fullName: 'Ram Rai',
    phone: '9800000001',
    active: true,
    createdAt: DateTime(2026, 12, 25),
    notes: 'Friday',
  );
  repo.rows['sita'] = Customer(
    id: 'sita',
    fullName: 'Sita Lama',
    phone: '9700000002',
    active: true,
    createdAt: DateTime(2026, 12, 26),
  );
  return repo;
}

void main() {
  testWidgets(
    'changing owner drops cached rows and fetches the new directory',
    (t) async {
      final auth = TestAuth();
      final sessions = Sessions();
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => sessions),
            repositoryProvider.overrideWithValue(auth),
          ],
          child: const MaterialApp(home: CustomersScreen()),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('First store'), findsOneWidget);
      auth.api.name = 'Second store';
      sessions.switchOwner();
      await t.pumpAndSettle();
      expect(auth.api.requests, 2);
      expect(find.text('First store'), findsNothing);
      expect(find.text('Second store'), findsOneWidget);
    },
  );
  testWidgets('next and previous load separate pages in order', (t) async {
    final repo = Directory();
    for (int i = 1; i <= 21; i++) {
      repo.rows['$i'] = Customer(
        id: '$i',
        fullName: 'Person $i',
        phone: '9800000001',
        active: true,
      );
    }
    await mount(t, repo);
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.text('Next'),
      260,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tap(t, 'Next');
    expect(repo.queries.last.page, 2);
    expect(find.text('Person 21'), findsOneWidget);
    await tap(t, 'Previous');
    expect(repo.queries.last.page, 1);
    expect(find.text('Person 1'), findsOneWidget);
  });

  test('name, Nepali mobile and optional email checks', () {
    for (final name in ['', '123', '!@', 'A', 'Ra9']) {
      expect(validateContact('fullName', name), isNotNull);
    }
    for (final name in ['राम  थापा', 'Sita Rai', 'D’Souza']) {
      expect(validateContact('fullName', name), isNull);
    }
    for (final number in [
      '',
      '1234567890',
      '+977 98000',
      '+44 9800000001',
      '98412A7899',
    ]) {
      expect(validateContact('phone', number), isNotNull);
    }
    for (final number in ['+977 980-000-0001', '९८०००००००१', '9700000002']) {
      expect(validateContact('phone', number), isNull);
    }
    expect(validateContact('email', ''), isNull);
    expect(validateContact('email', 'a@example.com'), isNull);
    expect(validateContact('email', 'a@'), isNotNull);
  });
  testWidgets('loading, first customer prompt and pull to refresh', (t) async {
    final repo = Directory()..pending = Completer<void>();
    await mount(t, repo);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    repo.pending!.complete();
    await t.pumpAndSettle();
    expect(find.textContaining('No customers yet'), findsOneWidget);
    expect(find.text('0 active customers'), findsOneWidget);
    await t.drag(find.byType(CustomScrollView), const Offset(0, 360));
    await t.pumpAndSettle();
    expect(repo.queries.length, 2);
  });
  testWidgets('error retry and debounced search retain shop count', (t) async {
    final repo = populated()..fail = true;
    await mount(t, repo);
    await t.pumpAndSettle();
    expect(find.text('Offline'), findsOneWidget);
    repo.fail = false;
    await tap(t, 'Try again');
    expect(find.text('Ram Rai'), findsOneWidget);
    expect(find.text('9700000002'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'R');
    await t.pump(const Duration(milliseconds: 220));
    await t.enterText(find.byType(TextField), 'Lama');
    await t.pump(const Duration(milliseconds: 330));
    expect(repo.queries.last.search, isEmpty);
    await t.pump(const Duration(milliseconds: 40));
    await t.pumpAndSettle();
    expect(repo.queries.last.search, 'Lama');
    expect(find.text('Ram Rai'), findsNothing);
    expect(find.text('Sita Lama'), findsOneWidget);
    expect(find.text('2 active customers'), findsOneWidget);
  });
  testWidgets(
    'required fields, invalid email, HTTP field errors and duplicate submission guard',
    (t) async {
      final repo = Directory();
      await mount(t, repo);
      await t.pumpAndSettle();
      await tap(t, 'Add customer');
      await tap(t, 'Save customer');
      expect(find.textContaining('at least two letters'), findsOneWidget);
      expect(find.textContaining('Enter 10 digits'), findsOneWidget);
      await t.enterText(
        find.byKey(const ValueKey('fullName')),
        '  माया   राई  ',
      );
      await t.enterText(
        find.byKey(const ValueKey('phone')),
        '+977 980-000-0001',
      );
      await t.enterText(find.byKey(const ValueKey('email')), 'abc@');
      await tap(t, 'Save customer');
      expect(repo.saves, 0);
      await t.enterText(find.byKey(const ValueKey('email')), '');
      repo.duplicate = true;
      await tap(t, 'Save customer');
      expect(find.text('Phone already saved'), findsOneWidget);
      expect(find.text('Already saved'), findsNothing);
      repo.duplicate = false;
      await t.enterText(
        find.byKey(const ValueKey('phone')),
        '+977 980-000-0002',
      );
      repo.pending = Completer<void>();
      await t.tap(find.text('Save customer'));
      await t.tap(find.text('Save customer'));
      await t.pump();
      expect(repo.saves, 2);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      repo.pending!.complete();
      await t.pumpAndSettle();
      expect(find.text('माया राई'), findsOneWidget);
      expect(find.text('Customer saved'), findsOneWidget);
      expect(repo.rows['new']!.phone, '+9779800000002');
    },
  );
  testWidgets('edit prepopulates and refreshes details and directory', (
    t,
  ) async {
    final repo = populated();
    await mount(t, repo);
    await t.pumpAndSettle();
    await tap(t, 'Ram Rai');
    expect(find.byTooltip('Call customer'), findsOneWidget);
    await tap(t, 'Edit customer');
    expect(find.text('Friday'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('fullName')), 'Ram Thapa');
    await tap(t, 'Save changes');
    expect(repo.saves, 1);
    expect(repo.rows['ram']!.fullName, 'Ram Thapa');
    expect(find.text('Save changes'), findsNothing);
    expect(find.text('Customer details'), findsOneWidget);
    await t.pumpAndSettle();
    expect(find.text('Ram Thapa'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    expect(find.text('Ram Thapa'), findsOneWidget);
    expect(find.text('Ram Rai'), findsNothing);
  });
  testWidgets('cancel, confirm archive, filter and restore', (t) async {
    final repo = populated();
    await mount(t, repo);
    await t.pumpAndSettle();
    await tap(t, 'Ram Rai');
    await tap(t, 'Archive customer');
    expect(find.textContaining('Their details'), findsOneWidget);
    await tap(t, 'Cancel');
    expect(repo.changes, 0);
    await tap(t, 'Archive customer');
    await tap(t, 'Archive');
    expect(find.text('1 active customer'), findsOneWidget);
    expect(find.text('Ram Rai'), findsNothing);
    await tap(t, 'Archived');
    await tap(t, 'Ram Rai');
    await tap(t, 'Restore customer');
    await tap(t, 'Restore');
    expect(find.text('No archived customers'), findsOneWidget);
    await tap(t, 'Active');
    expect(find.text('Ram Rai'), findsOneWidget);
    expect(repo.changes, 2);
  });
}

import 'fake_products.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:digital_khata/app.dart';
import 'package:digital_khata/core/api/api_exception.dart';
import 'package:digital_khata/core/theme/app_theme.dart';
import 'package:digital_khata/core/storage/token_storage.dart';
import 'package:digital_khata/core/router/app_router.dart';
import 'package:digital_khata/features/auth/data/auth_repository.dart';
import 'package:digital_khata/features/auth/providers/auth_provider.dart';
import 'package:digital_khata/features/auth/models/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeRepo extends AuthRepository {
  FakeRepo(this.role) : super(const TokenStorage());
  final Role role;
  int pings = 0;
  bool cleared = false;
  @override
  Future<User?> restore() async => User.fromJson({
    'role': role.name,
    'fullName': 'Test User',
    'id': '1',
    'phone': '9812345678',
    'status': 'ACTIVE',
    'store': {
      'name': 'Test Store',
      'address': 'Kathmandu',
      'profileCompleted': true,
    },
  });
  @override
  Future<bool> ping(Role role) async {
    pings++;
    return role == this.role;
  }

  @override
  Future<void> logout() async {
    cleared = true;
  }
}

class RejectedRepo extends FakeRepo {
  RejectedRepo() : super(Role.customer);
  @override
  Future<User?> restore() async =>
      throw const ApiException('Expired', status: 401);
  @override
  Future<void> logout() async => throw StateError('Storage unavailable');
}

void main() {
  test(
    'Rejected session leaves splash even if storage deletion fails',
    () async {
      final container = ProviderContainer.test(
        overrides: [repositoryProvider.overrideWithValue(RejectedRepo())],
      );
      await container.read(authProvider.notifier).restore();
      expect(container.read(authProvider).status, AuthStatus.loggedOut);
    },
  );
  for (final role in Role.values) {
    testWidgets('Restore, guard and logout ${role.name}', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      SharedPreferences.setMockInitialValues({'onboardingSeen': true});
      await tester.runAsync(() async {
        await GoogleFonts.pendingFonts([appTheme.textTheme]);
      });
      final repo = FakeRepo(role);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            fakeStock,
            fakeInventory,
            repositoryProvider.overrideWithValue(repo),
          ],
          child: const DigitalKhata(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      final router = ProviderScope.containerOf(
        tester.element(find.byType(DigitalKhata)),
      ).read(routerProvider);
      if (role == Role.owner) {
        expect(find.text('Sold today'), findsOneWidget);
      }
      router.go(role == Role.admin ? '/customer' : '/admin');
      await tester.pumpAndSettle();
      expect(router.state.uri.path, role.path);
      if (role == Role.owner) {
        await tester.tap(find.text('More'));
        await tester.pumpAndSettle();
      } else {
        router.go('/shopkeeper/stock');
        await tester.pumpAndSettle();
        expect(router.state.uri.path, role.path);
      }
      expect(find.text('Server check: OK'), findsOneWidget);
      expect(repo.pings, 1);
      await tester.ensureVisible(find.text('Log out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log out').last);
      await tester.pumpAndSettle();
      expect(repo.cleared, true);
      expect(router.canPop(), false);
      router.go('/admin');
      await tester.pumpAndSettle();
      expect(router.state.uri.path, '/welcome');
    });
  }
}

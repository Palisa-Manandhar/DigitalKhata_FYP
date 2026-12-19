import 'package:digital_khata/app.dart';
import 'package:digital_khata/core/router/app_router.dart';
import 'package:digital_khata/core/theme/app_theme.dart';
import 'package:digital_khata/core/widgets/page_dots.dart';
import 'package:digital_khata/features/auth/providers/auth_provider.dart';
import 'package:digital_khata/features/landing/screens/splash_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SignedOut extends AuthController {
  @override
  AuthState build() => const AuthState(AuthStatus.loggedOut);
}

const titles = [
  'Record sales and udhaar',
  'Know your stock',
  'Collect udhaar on time',
];

Future<void> launch(WidgetTester tester, {bool seen = false}) async {
  SharedPreferences.setMockInitialValues({if (seen) 'onboardingSeen': true});
  await tester.runAsync(() async {
    await GoogleFonts.pendingFonts([appTheme.textTheme]);
  });
  await tester.pumpWidget(
    ProviderScope(
      overrides: [authProvider.overrideWith(SignedOut.new)],
      child: const DigitalKhata(),
    ),
  );
  expect(find.byType(SplashScreen), findsOneWidget);
  await tester.pump(const Duration(milliseconds: 1499));
  expect(find.byType(SplashScreen), findsOneWidget);
  await tester.pump(const Duration(milliseconds: 1));
  await tester.pumpAndSettle();
  expect(find.byType(SplashScreen), findsNothing);
}

Future<void> tap(WidgetTester tester, String label) async {
  final target = find.text(label);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void slide(WidgetTester tester, int index) {
  expect(find.text(titles[index]).hitTestable(), findsOneWidget);
  expect(find.text(index == 2 ? 'Get started' : 'Next'), findsOneWidget);
  final dots = find.descendant(
    of: find.byType(PageDots),
    matching: find.byType(AnimatedContainer),
  );
  expect(dots, findsNWidgets(3));
  for (var i = 0; i < 3; i++) {
    expect(tester.getSize(dots.at(i)).width, i == index ? 24 : 8);
  }
}

Future<void> completed(WidgetTester tester) async {
  expect(find.text('Namaste!'), findsOneWidget);
  expect(
    (await SharedPreferences.getInstance()).getBool('onboardingSeen'),
    true,
  );
  final router = ProviderScope.containerOf(
    tester.element(find.byType(DigitalKhata)),
    listen: false,
  ).read(routerProvider);
  expect(router.canPop(), isFalse);
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
  expect(router.state.uri.path, '/welcome');
}

void main() {
  testWidgets('First visit shows splash for 1.5s then slide one', (
    tester,
  ) async {
    await launch(tester);
    slide(tester, 0);
  });
  testWidgets('Next changes titles, dots and final button', (tester) async {
    await launch(tester);
    await tap(tester, 'Next');
    slide(tester, 1);
    await tap(tester, 'Next');
    slide(tester, 2);
  });
  testWidgets('Swipes and dots work in both directions', (tester) async {
    await launch(tester);
    final pages = find.byType(PageView);
    for (final direction in [1, -1]) {
      await tester.drag(
        pages,
        Offset(-direction * tester.getSize(pages).width * .75, 0),
      );
      await tester.pumpAndSettle();
      slide(tester, direction == 1 ? 1 : 0);
    }
  });
  for (var i = 0; i < 3; i++) {
    testWidgets('Skip on slide ${i + 1} saves completion and clears history', (
      tester,
    ) async {
      await launch(tester);
      for (var j = 0; j < i; j++) {
        await tap(tester, 'Next');
      }
      await tap(tester, 'Skip');
      await completed(tester);
    });
  }
  testWidgets('Get started saves completion and clears history', (
    tester,
  ) async {
    await launch(tester);
    await tap(tester, 'Next');
    await tap(tester, 'Next');
    await tap(tester, 'Get started');
    await completed(tester);
  });
  testWidgets('Returning visit goes from splash to welcome', (tester) async {
    await launch(tester, seen: true);
    expect(find.byType(PageView), findsNothing);
    expect(find.text('Namaste!'), findsOneWidget);
  });
  for (final entry in {
    'Create account': 'Create your account',
    'Log in': 'Welcome back',
  }.entries) {
    testWidgets('Welcome opens ${entry.key}', (tester) async {
      await launch(tester, seen: true);
      await tap(tester, entry.key);
      expect(find.text(entry.value), findsOneWidget);
    });
  }
  testWidgets('Android back goes from slide three to two to one', (
    tester,
  ) async {
    await launch(tester);
    await tap(tester, 'Next');
    await tap(tester, 'Next');
    for (final index in [1, 0]) {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      slide(tester, index);
    }
  });
  testWidgets('Debug replay clears the flag and opens slide one', (
    tester,
  ) async {
    await launch(tester, seen: true);
    await tap(tester, 'Show intro again');
    slide(tester, 0);
    expect(
      (await SharedPreferences.getInstance()).containsKey('onboardingSeen'),
      false,
    );
  });
}

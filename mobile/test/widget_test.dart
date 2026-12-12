import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:digital_khata/core/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:digital_khata/app.dart';
import 'package:digital_khata/core/router/app_router.dart';
import 'package:digital_khata/features/landing/screens/onboarding_screen.dart';

void main() {
  testWidgets(
    'First visit, back, completion, account routes and returning visit',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      await tester.runAsync(() async {
        await GoogleFonts.pendingFonts([appTheme.textTheme]);
      });
      await tester.pumpWidget(const ProviderScope(child: DigitalKhata()));
      final appRouter = ProviderScope.containerOf(
        tester.element(find.byType(DigitalKhata)),
      ).read(routerProvider);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      Future<void> tap(String label) async {
        final target = find.text(label);
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap('Next');
      expect(find.text('Know your stock'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Record sales and udhaar'), findsOneWidget);
      await tap('Next');
      await tap('Next');
      await tap('Get started');
      expect(find.text('Namaste!'), findsOneWidget);
      for (final action in ['Log in', 'Create account']) {
        await tap(action);
        expect(
          find.text(
            action == 'Log in' ? 'Welcome back' : 'Create your account',
          ),
          findsOneWidget,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      appRouter.go('/splash');
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Namaste!'), findsOneWidget);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      appRouter.go('/onboarding');
      await tester.pumpAndSettle();
      expect(find.byType(OnboardingScreen), findsOneWidget);
      await tap('Next');
      await tap('Next');
      await tap('Skip');
      expect(find.text('Namaste!'), findsOneWidget);
      await tap('Create account');
      await tap('I own a shop');
      expect(find.text('Your shop'), findsOneWidget);
      await tap('Create account');
      expect(find.text('Please check the highlighted fields'), findsOneWidget);
      await tap('I am a customer');
      expect(find.text('Your shop'), findsNothing);
      await tap('Already have an account? Log in');
      expect(find.text('Welcome back'), findsOneWidget);
      final phone = find.byType(TextFormField).first;
      await tester.enterText(phone, '+977 9812345678');
      expect(find.text('9812345678'), findsOneWidget);
    },
  );
}

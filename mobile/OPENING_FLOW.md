# Digital Khata opening flow

Android shows a native launch image while Flutter starts. The Flutter splash reads a local preference. A first visit opens the three slides. Skip and Get started save completion and open Welcome. Later visits go straight from splash to Welcome. The amounts and reminders are examples.

## Dart files

Paths start at mobile/lib. The existing main, app, router, theme, button and two auth stubs were replaced. The other files below are new.

- `main.dart`  Starts Flutter and wraps the app in Riverpod's ProviderScope.
- `app.dart`  Connects the Material app to its theme and router.
- `core/router/app_router.dart`  Maps the five URLs to screens. go replaces the route and push keeps Welcome underneath an account screen.
- `core/storage/app_preferences.dart`  Reads and writes onboardingSeen on the device. Missing means first visit.
- `core/theme/app_colors.dart`  Stores the Flutter colour palette in one place.
- `core/theme/app_theme.dart`  Sets Material 3, Inter, mint surfaces and both button styles.
- `core/widgets/app_button.dart`  Gives each action a full-width button with a minimum height of 52.
- `core/widgets/app_logo.dart`  Builds the book and brand name in three variants.
- `core/widgets/page_dots.dart`  Animates the wider dot when the active slide changes.
- `features/landing/models/onboarding_item.dart`  Holds each slide's title, description and visual.
- `features/landing/screens/splash_screen.dart`  Fades in the logo and checks the saved flag after 1.5 seconds.
- `features/landing/screens/onboarding_screen.dart`  Controls swipes, buttons, Android back and saving completion.
- `features/landing/screens/welcome_screen.dart`  Places the card over the shopkeeper and opens account routes.
- `features/landing/widgets/onboarding_page.dart`  Lays out one scrollable slide.
- `features/landing/widgets/followup_preview_card.dart`  Shows three sample reminders. No SMS is sent.
- `features/landing/widgets/app_preview_card.dart`  Shows sample rupee totals and customer rows. StatusChip is shared by both cards.
- `features/landing/widgets/illustrations/record_illustration.dart`  Paints a receipt, phone and check mark to show a saved sale.
- `features/landing/widgets/illustrations/stock_illustration.dart`  Paints shelves and a reorder arrow.
- `features/landing/widgets/illustrations/shopkeeper_illustration.dart`  Paints the shopkeeper, laptop and shelves.
- `features/auth/screens/login_screen.dart`  Provides a temporary login page with back navigation.
- `features/auth/screens/register_screen.dart`  Provides a temporary registration page with back navigation.
- Deleted `features/landing/screens/landing_screen.dart` because the three separate screens now handle that flow.

## Project files

- Updated root `.gitignore` to exclude the local emulator disk.
- Added `mobile/tool/generate_app_icon.dart` to draw the white book on teal. Its output is `mobile/assets/icon/app_icon.png`.
- Updated `mobile/pubspec.yaml` for packages, fonts and generators. Flutter records exact versions in `mobile/pubspec.lock`.
- Replaced the counter demo in `mobile/test/widget_test.dart` with an opening-flow test.
- Updated `mobile/android/app/src/main/AndroidManifest.xml` to display Digital Khata.
- Added Inter Regular, Medium, SemiBold and Bold under `mobile/assets/fonts` for offline use. OFL.txt contains the font licence.

## Generated files

The Android launcher uses ic_launcher files and colors.xml. The launch theme uses styles.xml, launch_background.xml, background.png, splash.png and android12splash.png. Density folders supply different pixel sizes. Night folders support dark mode. v31 covers Android 12 and newer.

Flutter also refreshes platform plugin registration files when packages change. Temporary build files, tool caches and emulator state are excluded from this inventory.

- `mobile/android/app/src/main/res/drawable-hdpi/android12splash.png`
- `mobile/android/app/src/main/res/drawable-hdpi/ic_launcher_foreground.png`
- `mobile/android/app/src/main/res/drawable-hdpi/splash.png`
- `mobile/android/app/src/main/res/drawable-mdpi/android12splash.png`
- `mobile/android/app/src/main/res/drawable-mdpi/ic_launcher_foreground.png`
- `mobile/android/app/src/main/res/drawable-mdpi/splash.png`
- `mobile/android/app/src/main/res/drawable-night-hdpi/android12splash.png`
- `mobile/android/app/src/main/res/drawable-night-mdpi/android12splash.png`
- `mobile/android/app/src/main/res/drawable-night-xhdpi/android12splash.png`
- `mobile/android/app/src/main/res/drawable-night-xxhdpi/android12splash.png`
- `mobile/android/app/src/main/res/drawable-night-xxxhdpi/android12splash.png`
- `mobile/android/app/src/main/res/drawable-v21/background.png`
- `mobile/android/app/src/main/res/drawable-v21/launch_background.xml`
- `mobile/android/app/src/main/res/drawable-xhdpi/android12splash.png`
- `mobile/android/app/src/main/res/drawable-xhdpi/ic_launcher_foreground.png`
- `mobile/android/app/src/main/res/drawable-xhdpi/splash.png`
- `mobile/android/app/src/main/res/drawable-xxhdpi/android12splash.png`
- `mobile/android/app/src/main/res/drawable-xxhdpi/ic_launcher_foreground.png`
- `mobile/android/app/src/main/res/drawable-xxhdpi/splash.png`
- `mobile/android/app/src/main/res/drawable-xxxhdpi/android12splash.png`
- `mobile/android/app/src/main/res/drawable-xxxhdpi/ic_launcher_foreground.png`
- `mobile/android/app/src/main/res/drawable-xxxhdpi/splash.png`
- `mobile/android/app/src/main/res/drawable/background.png`
- `mobile/android/app/src/main/res/drawable/launch_background.xml`
- `mobile/android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml`
- `mobile/android/app/src/main/res/mipmap-hdpi/ic_launcher.png`
- `mobile/android/app/src/main/res/mipmap-mdpi/ic_launcher.png`
- `mobile/android/app/src/main/res/mipmap-xhdpi/ic_launcher.png`
- `mobile/android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png`
- `mobile/android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png`
- `mobile/android/app/src/main/res/values-night-v31/styles.xml`
- `mobile/android/app/src/main/res/values-night/styles.xml`
- `mobile/android/app/src/main/res/values-v31/styles.xml`
- `mobile/android/app/src/main/res/values/colors.xml`
- `mobile/android/app/src/main/res/values/styles.xml`
- `mobile/assets/fonts/Inter-Bold.ttf`
- `mobile/assets/fonts/Inter-Medium.ttf`
- `mobile/assets/fonts/Inter-Regular.ttf`
- `mobile/assets/fonts/Inter-SemiBold.ttf`
- `mobile/assets/fonts/OFL.txt`
- `mobile/linux/flutter/generated_plugins.cmake`
- `mobile/macos/Flutter/GeneratedPluginRegistrant.swift`
- `mobile/windows/flutter/generated_plugins.cmake`

Flutter updates these local files automatically. They stay out of Git.

- `mobile/android/local.properties` holds local SDK paths.
- `mobile/.flutter-plugins-dependencies` records installed plugins.
- `mobile/android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java` and `mobile/ios/Runner/GeneratedPluginRegistrant.m` register plugins.
- `mobile/ios/Flutter/ephemeral/.swift_pm.lock` and `mobile/macos/Flutter/ephemeral/.swift_pm.lock` coordinate Swift package updates.

## Seeing the slides again

In Android Settings, open Apps, Digital Khata, Storage & cache, then Clear storage. This clears all local app data. Reopen Digital Khata.

## Next step

Build and validate the registration and login forms, connect them to authentication, store session credentials securely and route signed-in users to the correct home screen.
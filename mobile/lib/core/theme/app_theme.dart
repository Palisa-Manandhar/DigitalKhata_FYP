import 'package:material_ui/material_ui.dart';
import 'package:digital_khata/core/theme/app_colors.dart';
import 'package:google_fonts/google_fonts.dart';

final _shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
final appTheme = ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: mint,
  colorScheme: ColorScheme.fromSeed(
    seedColor: teal,
    primary: navy,
    surface: mint,
  ),
  textTheme: GoogleFonts.interTextTheme().apply(
    bodyColor: slate,
    displayColor: navy,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: navy,
      foregroundColor: white,
      elevation: 3,
      shadowColor: navy.withValues(alpha: .3),
      shape: _shape,
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: navy,
      side: const BorderSide(color: navy, width: 1.5),
      shape: _shape,
    ),
  ),
);

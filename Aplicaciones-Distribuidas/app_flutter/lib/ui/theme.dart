import 'package:flutter/material.dart';

abstract final class AppColors {
  // Royal glimmer: neutral surfaces, one primary action and semantic accents.
  static const bronze = Color(0xFFAD7C4B);
  static const gold = Color(0xFFC7984F);
  static const primary = Color(0xFF293C7C);
  static const green = Color(0xFF024944);
  static const burgundy = Color(0xFF812B4A);
  static const ink = Color(0xFF252A36);
  static const background = Color(0xFFF7F8FA);
  static const subtle = Color(0xFFF0F2F6);
  static const selected = Color(0xFFE8ECF7);
  static const successSurface = Color(0xFFE7F1EE);
  static const warningSurface = Color(0xFFFBF3E6);
  static const muted = Color(0xFF5B6272);
  static const border = Color(0xFFDCE0E7);
  static const controlBorder = Color(0xFF7A8292);
}

final inventoryTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: AppColors.ink,
    outline: AppColors.controlBorder,
    secondaryContainer: AppColors.selected,
    onSecondaryContainer: AppColors.ink,
    surfaceTint: Colors.transparent,
  ),
  scaffoldBackgroundColor: AppColors.background,
  fontFamily: 'InventorySans',
  textTheme: const TextTheme(
    headlineLarge: TextStyle(
      fontFamily: 'Manrope',
      fontSize: 36,
      fontWeight: FontWeight.w700,
      letterSpacing: -1.2,
    ),
    headlineSmall: TextStyle(
      fontFamily: 'Manrope',
      fontSize: 24,
      fontWeight: FontWeight.w700,
      letterSpacing: -.5,
    ),
    titleLarge: TextStyle(
      fontFamily: 'Manrope',
      fontSize: 20,
      fontWeight: FontWeight.w700,
    ),
    titleMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    bodyMedium: TextStyle(fontSize: 14, height: 1.45),
    bodySmall: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.4),
  ),
  chipTheme: ChipThemeData(
    backgroundColor: Colors.white,
    selectedColor: AppColors.selected,
    checkmarkColor: AppColors.primary,
    side: const BorderSide(color: AppColors.controlBorder),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
    labelStyle: const TextStyle(
      fontFamily: 'InventorySans',
      fontSize: 13,
      color: AppColors.ink,
    ),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: const BorderSide(color: AppColors.controlBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: const BorderSide(color: AppColors.controlBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: const BorderSide(color: AppColors.primary, width: 2),
    ),
    errorMaxLines: 3,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      minimumSize: const Size(48, 48),
      textStyle: const TextStyle(
        fontFamily: 'Manrope',
        fontWeight: FontWeight.w700,
        fontSize: 13,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(48, 48),
      side: const BorderSide(color: AppColors.controlBorder),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
  ),
  iconButtonTheme: IconButtonThemeData(
    style: IconButton.styleFrom(
      foregroundColor: AppColors.muted,
      minimumSize: const Size(48, 48),
    ),
  ),
  dividerTheme: const DividerThemeData(color: AppColors.border, thickness: 1),
  snackBarTheme: const SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: AppColors.primary,
  ),
);

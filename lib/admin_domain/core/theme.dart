import 'package:flutter/material.dart';

class AppTheme {
  static final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier<ThemeMode>(ThemeMode.light);

  static bool get isDark => themeModeNotifier.value == ThemeMode.dark;

  static const Color primary      = Color(0xFF1A6B5A);
  static const Color primaryLight = Color(0xFF2E9B82);
  static const Color accent       = Color(0xFF00C896);

  static Color get bgPage  => isDark ? const Color(0xFF0F172A) : const Color(0xFFF5F7FA);
  static Color get bgCard  => isDark ? const Color(0xFF1E293B) : Colors.white;
  static Color get bgInput => isDark ? const Color(0xFF121B28) : const Color(0xFFF0F4F8);

  static Color get textPrimary   => isDark ? const Color(0xFFF8FAFC) : const Color(0xFF1A202C);
  static Color get textSecondary => isDark ? const Color(0xFFCBD5E1) : const Color(0xFF718096);
  static Color get textHint      => isDark ? const Color(0xFF94A3B8) : const Color(0xFFA0AEC0);

  static Color get border  => isDark ? const Color(0xFF273548) : const Color(0xFFE2E8F0);
  static Color get divider => isDark ? const Color(0xFF1E293B) : const Color(0xFFEDF2F7);

  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error   = Color(0xFFEF4444);
  static const Color info    = Color(0xFF3B82F6);

  static Color get statusActive        => isDark ? const Color(0xFF065F46) : const Color(0xFFE6F4F1);
  static Color get statusActiveText    => isDark ? const Color(0xFF34D399) : const Color(0xFF1A6B5A);
  static Color get statusInactive      => isDark ? const Color(0xFF991B1B) : const Color(0xFFFEF3F2);
  static Color get statusInactiveText  => isDark ? const Color(0xFFFCA5A5) : const Color(0xFFE53E3E);
  static Color get statusPending       => isDark ? const Color(0xFF78350F) : const Color(0xFFFFFBEB);
  static Color get statusPendingText   => isDark ? const Color(0xFFFBBF24) : const Color(0xFFD69E2E);
  static Color get statusCompleted     => isDark ? const Color(0xFF065F46) : const Color(0xFFEBF8F0);
  static Color get statusCompletedText => isDark ? const Color(0xFF34D399) : const Color(0xFF38A169);

  static ThemeData get lightTheme => _buildTheme(Brightness.light);
  static ThemeData get darkTheme  => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final dark = brightness == Brightness.dark;

    final coreBackground = dark ? const Color(0xFF0F172A) : const Color(0xFFF5F7FA);
    final coreSurface    = dark ? const Color(0xFF1E293B) : Colors.white;
    final coreInputFill  = dark ? const Color(0xFF121B28) : const Color(0xFFF0F4F8);
    final coreLineColor  = dark ? const Color(0xFF273548) : const Color(0xFFE2E8F0);
    final coreTxtMain    = dark ? const Color(0xFFF8FAFC) : const Color(0xFF1A202C);
    final coreTxtMuted   = dark ? const Color(0xFFCBD5E1) : const Color(0xFF718096);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: coreBackground,

      appBarTheme: AppBarTheme(
        backgroundColor: coreSurface,
        foregroundColor: coreTxtMain,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: coreTxtMain, fontSize: 18,
          fontWeight: FontWeight.w700, letterSpacing: -0.3,
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: coreInputFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: coreLineColor)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: coreLineColor)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: primary, width: 1.5)),
        errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: error, width: 1)),
        focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: error, width: 1.5)),
        hintStyle: TextStyle(color: coreTxtMuted.withOpacity(0.5), fontSize: 14),
        labelStyle: TextStyle(color: coreTxtMuted, fontSize: 14),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: -0.2),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),

      textTheme: TextTheme(
        bodyLarge: TextStyle(color: coreTxtMain),
        bodyMedium: TextStyle(color: coreTxtMuted),
      ),
    );
  }
}

class AppText {
  static TextStyle get h1      => TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppTheme.textPrimary, letterSpacing: -0.5);
  static TextStyle get h2      => TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppTheme.textPrimary, letterSpacing: -0.3);
  static TextStyle get h3      => TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary);
  static TextStyle get title   => TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppTheme.textPrimary);
  static TextStyle get titleSm => TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary);
  static TextStyle get body    => TextStyle(fontSize: 15, color: AppTheme.textPrimary, height: 1.5);
  static TextStyle get bodyMd  => TextStyle(fontSize: 14, color: AppTheme.textSecondary, height: 1.5);
  static TextStyle get caption => TextStyle(fontSize: 12, color: AppTheme.textHint);
  static TextStyle get label   => TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textSecondary);
}
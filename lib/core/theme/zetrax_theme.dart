import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'zetrax_tokens.dart';

/// Builds Material 3 and Cupertino themes aligned with Zetrax Figma Foundations.
abstract final class ZetraxTheme {
  static TextTheme _buildTextTheme(ZetraxColors colors) {
    final base = GoogleFonts.interTextTheme();
    return base.copyWith(
      displaySmall: base.displaySmall?.copyWith(
        fontSize: 32,
        height: 40 / 32,
        fontWeight: FontWeight.w600,
        color: colors.text,
        letterSpacing: 0,
      ),
      headlineMedium: base.headlineMedium?.copyWith(
        fontSize: 24,
        height: 32 / 24,
        fontWeight: FontWeight.w600,
        color: colors.text,
        letterSpacing: 0,
      ),
      titleLarge: base.titleLarge?.copyWith(
        fontSize: 18,
        height: 24 / 18,
        fontWeight: FontWeight.w600,
        color: colors.text,
        letterSpacing: 0,
      ),
      bodyLarge: base.bodyLarge?.copyWith(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w400,
        color: colors.text,
        letterSpacing: 0,
      ),
      labelLarge: base.labelLarge?.copyWith(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w600,
        color: colors.text,
        letterSpacing: 0,
      ),
      bodySmall: base.bodySmall?.copyWith(
        fontSize: 13,
        height: 16 / 13,
        fontWeight: FontWeight.w400,
        color: colors.muted,
        letterSpacing: 0,
      ),
      labelSmall: base.labelSmall?.copyWith(
        fontSize: 13,
        height: 16 / 13,
        fontWeight: FontWeight.w600,
        color: colors.text,
        letterSpacing: 0,
      ),
    );
  }

  static ThemeData materialLight([ZetraxAccent accent = ZetraxAccent.emerald]) {
    final colors = ZetraxColors.light(accent);
    final textTheme = _buildTextTheme(colors);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: colors.background,
      colorScheme: ColorScheme.light(
        primary: colors.primary,
        onPrimary: colors.onPrimary,
        secondary: colors.tint,
        onSecondary: colors.primaryText,
        surface: colors.surface,
        onSurface: colors.text,
        error: colors.expense,
        onError: Colors.white,
        outline: colors.border,
      ),
      textTheme: textTheme,
      dividerColor: colors.border,
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ZetraxRadius.card),
        ),
        margin: EdgeInsets.zero,
      ),
    );
  }

  static ThemeData materialDark([ZetraxAccent accent = ZetraxAccent.emerald]) {
    final colors = ZetraxColors.dark(accent);
    final textTheme = _buildTextTheme(colors);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: colors.background,
      colorScheme: ColorScheme.dark(
        primary: colors.primary,
        onPrimary: colors.onPrimary,
        secondary: colors.tint,
        onSecondary: colors.primaryText,
        surface: colors.surface,
        onSurface: colors.text,
        error: colors.expense,
        onError: Colors.white,
        outline: colors.border,
      ),
      textTheme: textTheme,
      dividerColor: colors.border,
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ZetraxRadius.card),
        ),
        margin: EdgeInsets.zero,
      ),
    );
  }

  static CupertinoThemeData cupertinoLight([
    ZetraxAccent accent = ZetraxAccent.emerald,
  ]) {
    final colors = ZetraxColors.light(accent);
    return CupertinoThemeData(
      brightness: Brightness.light,
      primaryColor: colors.primary,
      primaryContrastingColor: colors.onPrimary,
      scaffoldBackgroundColor: colors.background,
      barBackgroundColor: colors.glass,
      textTheme: CupertinoTextThemeData(
        textStyle: GoogleFonts.inter(
          fontSize: 16,
          height: 24 / 16,
          color: colors.text,
        ),
      ),
    );
  }

  static CupertinoThemeData cupertinoDark([
    ZetraxAccent accent = ZetraxAccent.emerald,
  ]) {
    final colors = ZetraxColors.dark(accent);
    return CupertinoThemeData(
      brightness: Brightness.dark,
      primaryColor: colors.primary,
      primaryContrastingColor: colors.onPrimary,
      scaffoldBackgroundColor: colors.background,
      barBackgroundColor: colors.glass,
      textTheme: CupertinoTextThemeData(
        textStyle: GoogleFonts.inter(
          fontSize: 16,
          height: 24 / 16,
          color: colors.text,
        ),
      ),
    );
  }
}

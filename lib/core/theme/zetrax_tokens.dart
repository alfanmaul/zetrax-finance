import 'package:flutter/material.dart';

/// Accent color presets available in Personalization & Appearance settings.
enum ZetraxAccent {
  emerald('Hijau Zamrud', Color(0xFF16A34A), Color(0xFF22C55E), Color(0xFF15803D), Color(0xFFE7F5EB), Color(0xFF153322)),
  teal('Hijau Toska', Color(0xFF0D9488), Color(0xFF2DD4BF), Color(0xFF0F766E), Color(0xFFE6F7F5), Color(0xFF133330)),
  forest('Hutan Dalam', Color(0xFF15803D), Color(0xFF4ADE80), Color(0xFF166534), Color(0xFFDCFCE7), Color(0xFF143320)),
  blue('Biru Tenang', Color(0xFF2563EB), Color(0xFF60A5FA), Color(0xFF1D4ED8), Color(0xFFE8F0FE), Color(0xFF162742));

  const ZetraxAccent(
    this.label,
    this.lightPrimary,
    this.darkPrimary,
    this.lightPrimaryText,
    this.lightTint,
    this.darkTint,
  );

  final String label;
  final Color lightPrimary;
  final Color darkPrimary;
  final Color lightPrimaryText;
  final Color lightTint;
  final Color darkTint;
}

/// Balance hero card visual style from Profile Personalization.
enum BalanceCardStyle {
  gradientGlass('Gradien Kaca'),
  solidGreen('Hijau Solid'),
  minimalSurface('Minimalis');

  const BalanceCardStyle(this.label);
  final String label;
}

/// Design system spacing & radius constants matching Figma Zetrax-UI-UX.
abstract final class ZetraxSpace {
  static const double s0 = 0;
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s24 = 24;
  static const double s32 = 32;
}

abstract final class ZetraxRadius {
  static const double small = 8;
  static const double button = 16;
  static const double card = 20;
  static const double sheet = 28;
  static const double pill = 100;
}

/// Semantic color tokens for Light and Dark modes extracted from Figma & PRD.
@immutable
class ZetraxColors extends ThemeExtension<ZetraxColors> {
  const ZetraxColors({
    required this.primary,
    required this.primaryText,
    required this.onPrimary,
    required this.tint,
    required this.income,
    required this.incomeText,
    required this.expense,
    required this.expenseText,
    required this.warning,
    required this.warningText,
    required this.background,
    required this.surface,
    required this.raised,
    required this.border,
    required this.text,
    required this.muted,
    required this.glass,
    required this.glassBorder,
    required this.gradientTop,
    required this.gradientMid,
    required this.gradientBottom,
    required this.scrim,
  });

  final Color primary;
  final Color primaryText;
  final Color onPrimary;
  final Color tint;
  final Color income;
  final Color incomeText;
  final Color expense;
  final Color expenseText;
  final Color warning;
  final Color warningText;
  final Color background;
  final Color surface;
  final Color raised;
  final Color border;
  final Color text;
  final Color muted;
  final Color glass;
  final Color glassBorder;
  final Color gradientTop;
  final Color gradientMid;
  final Color gradientBottom;
  final Color scrim;

  bool get isDark => background.computeLuminance() < 0.2;

  factory ZetraxColors.light([ZetraxAccent accent = ZetraxAccent.emerald]) {
    return ZetraxColors(
      primary: accent.lightPrimary,
      primaryText: accent.lightPrimaryText,
      onPrimary: const Color(0xFF082B15),
      tint: accent.lightTint,
      income: const Color(0xFF16A34A),
      incomeText: const Color(0xFF15803D),
      expense: const Color(0xFFEF4444),
      expenseText: const Color(0xFFB91C1C),
      warning: const Color(0xFFF59E0B),
      warningText: const Color(0xFF92400E),
      background: const Color(0xFFF7FAF8),
      surface: const Color(0xFFFFFFFF),
      raised: const Color(0xFFEEF3EF),
      border: const Color(0xFFDFE7E1),
      text: const Color(0xFF0F172A),
      muted: const Color(0xFF475569),
      glass: const Color(0xB3FFFFFF),
      glassBorder: const Color(0xE6FFFFFF),
      gradientTop: const Color(0xFFE8FBF0),
      gradientMid: const Color(0xFFCFF5DD),
      gradientBottom: const Color(0xFFF4FCF7),
      scrim: const Color(0x52082B15),
    );
  }

  factory ZetraxColors.dark([ZetraxAccent accent = ZetraxAccent.emerald]) {
    return ZetraxColors(
      primary: accent.darkPrimary,
      primaryText: const Color(0xFF4ADE80),
      onPrimary: const Color(0xFF082B15),
      tint: accent.darkTint,
      income: const Color(0xFF22C55E),
      incomeText: const Color(0xFF4ADE80),
      expense: const Color(0xFFEF4444),
      expenseText: const Color(0xFFFCA5A5),
      warning: const Color(0xFFF59E0B),
      warningText: const Color(0xFFFBBF24),
      background: const Color(0xFF0B0F0D),
      surface: const Color(0xFF141A17),
      raised: const Color(0xFF202A24),
      border: const Color(0xFF2C3830),
      text: const Color(0xFFF1F5F9),
      muted: const Color(0xFF94A3B8),
      glass: const Color(0xC2202A24),
      glassBorder: const Color(0x29FFFFFF),
      gradientTop: const Color(0xFF04140C),
      gradientMid: const Color(0xFF0A2A1A),
      gradientBottom: const Color(0xFF071A10),
      scrim: const Color(0x8004140C),
    );
  }

  @override
  ZetraxColors copyWith({
    Color? primary,
    Color? primaryText,
    Color? onPrimary,
    Color? tint,
    Color? income,
    Color? incomeText,
    Color? expense,
    Color? expenseText,
    Color? warning,
    Color? warningText,
    Color? background,
    Color? surface,
    Color? raised,
    Color? border,
    Color? text,
    Color? muted,
    Color? glass,
    Color? glassBorder,
    Color? gradientTop,
    Color? gradientMid,
    Color? gradientBottom,
    Color? scrim,
  }) {
    return ZetraxColors(
      primary: primary ?? this.primary,
      primaryText: primaryText ?? this.primaryText,
      onPrimary: onPrimary ?? this.onPrimary,
      tint: tint ?? this.tint,
      income: income ?? this.income,
      incomeText: incomeText ?? this.incomeText,
      expense: expense ?? this.expense,
      expenseText: expenseText ?? this.expenseText,
      warning: warning ?? this.warning,
      warningText: warningText ?? this.warningText,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      raised: raised ?? this.raised,
      border: border ?? this.border,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      glass: glass ?? this.glass,
      glassBorder: glassBorder ?? this.glassBorder,
      gradientTop: gradientTop ?? this.gradientTop,
      gradientMid: gradientMid ?? this.gradientMid,
      gradientBottom: gradientBottom ?? this.gradientBottom,
      scrim: scrim ?? this.scrim,
    );
  }

  @override
  ZetraxColors lerp(ThemeExtension<ZetraxColors>? other, double t) {
    if (other is! ZetraxColors) return this;
    return ZetraxColors(
      primary: Color.lerp(primary, other.primary, t)!,
      primaryText: Color.lerp(primaryText, other.primaryText, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      tint: Color.lerp(tint, other.tint, t)!,
      income: Color.lerp(income, other.income, t)!,
      incomeText: Color.lerp(incomeText, other.incomeText, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      expenseText: Color.lerp(expenseText, other.expenseText, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningText: Color.lerp(warningText, other.warningText, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      raised: Color.lerp(raised, other.raised, t)!,
      border: Color.lerp(border, other.border, t)!,
      text: Color.lerp(text, other.text, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      glass: Color.lerp(glass, other.glass, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      gradientTop: Color.lerp(gradientTop, other.gradientTop, t)!,
      gradientMid: Color.lerp(gradientMid, other.gradientMid, t)!,
      gradientBottom: Color.lerp(gradientBottom, other.gradientBottom, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
    );
  }
}

extension ZetraxColorContext on BuildContext {
  ZetraxColors get zc {
    final scoped = ZetraxColorsScope.maybeOf(this);
    if (scoped != null) return scoped;
    final ext = Theme.of(this).extension<ZetraxColors>();
    if (ext != null) return ext;
    return Theme.of(this).brightness == Brightness.dark
        ? ZetraxColors.dark()
        : ZetraxColors.light();
  }
}

/// InheritedWidget providing [ZetraxColors] identically across Material,
/// Cupertino, and AdaptiveApp routes.
class ZetraxColorsScope extends InheritedWidget {
  const ZetraxColorsScope({
    super.key,
    required this.colors,
    required super.child,
  });

  final ZetraxColors colors;

  static ZetraxColors? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<ZetraxColorsScope>()
        ?.colors;
  }

  @override
  bool updateShouldNotify(covariant ZetraxColorsScope oldWidget) =>
      colors != oldWidget.colors;
}

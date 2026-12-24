import 'package:flutter/material.dart';

/// Brand palette for ileny.
///
/// These are the raw brand constants — the values that mean the same thing
/// regardless of who is looking at them or in which brightness. They mirror
/// the web client's `--primary-*` and `--brand-accent` scales in
/// `front-end/web/src/styles/globals.css`; keep the two in step.
///
/// Screens should **not** read from this class directly. Colors that depend on
/// brightness (anything used as a background, a surface, or as type) live on
/// [AppPalette] and are reached with `context.palette`. Reading a `const` from
/// here inside a widget is exactly what makes a screen unreadable in dark mode.
class AppColors {
  AppColors._();

  // Brand primary scale — ileny deep green, from ileny_mark.svg.
  static const Color primary50 = Color(0xFFEFF6F2);
  static const Color primary100 = Color(0xFFD9E8E0);
  static const Color primary200 = Color(0xFFB3CDC0);
  static const Color primary300 = Color(0xFF7FA695);
  static const Color primary400 = Color(0xFF4C7E6B);
  static const Color primary500 = Color(0xFF2E5C4B);
  static const Color primary600 = Color(0xFF21483A);
  static const Color primary700 = Color(0xFF1E4038);
  static const Color primary800 = Color(0xFF1A3830);
  static const Color primary900 = Color(0xFF12241D);

  // Brand accent — ileny terracotta, from ileny_mark.svg.
  static const Color accent = Color(0xFFCC6B40);
}

/// Every color that changes with brightness, resolved from the ambient theme.
///
/// Registered as a [ThemeExtension] on both themes in `AppTheme`, so a widget
/// reaches it with `context.palette.textMuted` and automatically gets the right
/// value in light and dark. The field names are semantic (`textMuted`,
/// `surfaceAlt`) rather than literal (`grey`, `cream`) so that swapping a value
/// stays a one-line change here.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.brightness,
    required this.primary,
    required this.primarySoft,
    required this.onPrimary,
    required this.accent,
    required this.accentInk,
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.inputFill,
    required this.inputBorder,
    required this.textHeading,
    required this.textBody,
    required this.textMuted,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
    required this.shadowTint,
  });

  final Brightness brightness;

  /// Brand green as it should appear on this brightness's background — the
  /// deep #22483A in light, lifted to a sage in dark where the deep green is
  /// unreadable as type. Safe both as type and as an icon color.
  final Color primary;

  /// Tinted brand fill for chips, selected states, and icon plates.
  final Color primarySoft;

  /// Type/icon color that sits on top of a [primary] fill.
  final Color onPrimary;

  /// Terracotta as a *fill* — buttons, rules, indicators. Not type: at 3.6:1 on
  /// the paper background it fails AA at small sizes.
  final Color accent;

  /// Terracotta as *type*. Same hue, darkened (light) or lightened (dark) to
  /// clear AA. Use this anywhere the accent carries words.
  final Color accentInk;

  /// The page itself — warm paper, never pure white.
  final Color background;

  /// Cards and raised surfaces, one step off [background].
  final Color surface;

  /// Recessed fills: KPI plates, list-row backgrounds, empty states.
  final Color surfaceAlt;

  /// Hairline dividers and card outlines.
  final Color border;

  final Color inputFill;
  final Color inputBorder;

  /// Display type — titles and figures. The highest-contrast ink.
  final Color textHeading;

  /// Ordinary body copy.
  final Color textBody;

  /// Captions, labels, secondary rows. Still clears AA on [background].
  final Color textMuted;

  final Color success;
  final Color warning;
  final Color danger;
  final Color info;

  /// Shadows are tinted with the ink hue rather than neutral black: on a warm
  /// paper background a grey shadow goes muddy.
  final Color shadowTint;

  /// Three elevation steps, so "how raised is this" stays a question with three
  /// answers: [elevation1] resting surfaces, [elevation2] things that pop,
  /// [elevation3] things above the whole page. Each is a stacked pair — a tight
  /// contact shadow plus a wide soft one — because a single blurred shadow
  /// reads as a 2015 drop shadow.
  /// Resting surfaces carry no shadow in the redesign (lines, not boxes).
  List<BoxShadow> get elevation1 => const [];

  List<BoxShadow> get elevation2 => [
        BoxShadow(
          color: shadowTint.withValues(alpha: brightness == Brightness.dark ? 0.40 : 0.04),
          blurRadius: 2,
          offset: const Offset(0, 1),
        ),
        BoxShadow(
          color: shadowTint.withValues(alpha: brightness == Brightness.dark ? 0.60 : 0.12),
          blurRadius: 20,
          spreadRadius: -8,
          offset: const Offset(0, 8),
        ),
      ];

  List<BoxShadow> get elevation3 => [
        BoxShadow(
          color: shadowTint.withValues(alpha: brightness == Brightness.dark ? 0.50 : 0.05),
          blurRadius: 2,
          offset: const Offset(0, 1),
        ),
        BoxShadow(
          color: shadowTint.withValues(alpha: brightness == Brightness.dark ? 0.70 : 0.16),
          blurRadius: 32,
          spreadRadius: -12,
          offset: const Offset(0, 16),
        ),
      ];

  /// The redesign (ileny-design/DEVELOPER-GUIDE.md): every value below is one of the design's
  /// tokens from [IlenyColors.light], so the ~100 screens that read `context.palette` take the
  /// new look without each being edited. New code should read `context.il` directly.
  ///
  /// The old status colours fold into the design's three meanings: green for normal and done,
  /// copper ink for anything that needs looking at, and soft ink for plain information.
  static const AppPalette light = AppPalette(
    brightness: Brightness.light,
    primary: Color(0xFF21483A), // il primary / accent
    primarySoft: Color(0xFFEEF3F0), // il accentTint
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFCC6B40), // il attention: dots and bars only
    accentInk: Color(0xFF97431F), // il attentionInk
    background: Color(0xFFFFFFFF), // il surface
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF4F1EC), // il surfaceTint
    border: Color(0xFFEAE6DF), // il line
    inputFill: Color(0xFFFFFFFF),
    inputBorder: Color(0xFFDDD8CF), // il lineStrong
    textHeading: Color(0xFF1D1B18), // il ink
    textBody: Color(0xFF57524A), // il inkSoft
    textMuted: Color(0xFF69645B), // il inkMuted
    success: Color(0xFF21483A),
    warning: Color(0xFF97431F),
    danger: Color(0xFF97431F),
    info: Color(0xFF57524A),
    shadowTint: Color(0xFF1D1B18),
  );

  /// Dark, from [IlenyColors.dark]. [primary] is the design's dark *accent* (#9CC3B0), not its
  /// dark primary fill: this app uses `palette.primary` as type far more than as a fill, and the
  /// fill green is unreadable as words on the dark surface. Main buttons take the design's fill
  /// green directly in `AppTheme`.
  static const AppPalette dark = AppPalette(
    brightness: Brightness.dark,
    primary: Color(0xFF9CC3B0),
    primarySoft: Color(0xFF1F3129),
    onPrimary: Color(0xFF141614),
    accent: Color(0xFFD9794E),
    accentInk: Color(0xFFE59A73),
    background: Color(0xFF141614),
    surface: Color(0xFF141614),
    surfaceAlt: Color(0xFF222522),
    border: Color(0xFF2A2D2A),
    inputFill: Color(0xFF141614),
    inputBorder: Color(0xFF3B3F3B),
    textHeading: Color(0xFFECEAE4),
    textBody: Color(0xFFBDB8AD),
    textMuted: Color(0xFFA39E94),
    success: Color(0xFF9CC3B0),
    warning: Color(0xFFE59A73),
    danger: Color(0xFFE59A73),
    info: Color(0xFFBDB8AD),
    shadowTint: Color(0xFF000000),
  );

  @override
  AppPalette copyWith({
    Brightness? brightness,
    Color? primary,
    Color? primarySoft,
    Color? onPrimary,
    Color? accent,
    Color? accentInk,
    Color? background,
    Color? surface,
    Color? surfaceAlt,
    Color? border,
    Color? inputFill,
    Color? inputBorder,
    Color? textHeading,
    Color? textBody,
    Color? textMuted,
    Color? success,
    Color? warning,
    Color? danger,
    Color? info,
    Color? shadowTint,
  }) {
    return AppPalette(
      brightness: brightness ?? this.brightness,
      primary: primary ?? this.primary,
      primarySoft: primarySoft ?? this.primarySoft,
      onPrimary: onPrimary ?? this.onPrimary,
      accent: accent ?? this.accent,
      accentInk: accentInk ?? this.accentInk,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      border: border ?? this.border,
      inputFill: inputFill ?? this.inputFill,
      inputBorder: inputBorder ?? this.inputBorder,
      textHeading: textHeading ?? this.textHeading,
      textBody: textBody ?? this.textBody,
      textMuted: textMuted ?? this.textMuted,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      info: info ?? this.info,
      shadowTint: shadowTint ?? this.shadowTint,
    );
  }

  @override
  AppPalette lerp(covariant AppPalette? other, double t) {
    if (other == null) return this;
    return AppPalette(
      brightness: t < 0.5 ? brightness : other.brightness,
      primary: Color.lerp(primary, other.primary, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentInk: Color.lerp(accentInk, other.accentInk, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      border: Color.lerp(border, other.border, t)!,
      inputFill: Color.lerp(inputFill, other.inputFill, t)!,
      inputBorder: Color.lerp(inputBorder, other.inputBorder, t)!,
      textHeading: Color.lerp(textHeading, other.textHeading, t)!,
      textBody: Color.lerp(textBody, other.textBody, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      info: Color.lerp(info, other.info, t)!,
      shadowTint: Color.lerp(shadowTint, other.shadowTint, t)!,
    );
  }
}

extension AppPaletteContext on BuildContext {
  /// The brightness-aware palette. Falls back to [AppPalette.light] only if a
  /// widget is built outside `AppTheme`, which in practice means a test that
  /// pumped a bare `MaterialApp`.
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// The type system, matching the web client's editorial pairing: a
/// high-contrast serif carries display type (screen titles, card titles, KPI
/// figures), and Inter carries everything functional (nav, lists, forms) where
/// it still out-reads a serif at small sizes.
///
/// Only the weight axis of Fraunces is used — the optical-size and "wonk" axes
/// stay at their defaults, which is the sober, book-typographic end of the
/// family, exactly as `globals.css` sets it on the web.
class AppTypography {
  AppTypography._();

  /// Display serif. Reach for this deliberately; the [TextTheme] below already
  /// applies it to the display/headline/titleLarge slots.
  static TextStyle display({
    required double size,
    FontWeight weight = FontWeight.w500,
    Color? color,
    double? height,
  }) {
    return GoogleFonts.fraunces(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      // Fraunces is drawn generously; headlines need the air taken back out.
      letterSpacing: size * -0.015,
    );
  }

  /// A small label above a figure or a group. The redesign drops the letterspaced
  /// small caps: it is plain 13px text in the muted ink.
  static TextStyle eyebrow(Color color) {
    return GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w400, color: color, height: 1.3);
  }

  /// Figures that sit in a column and must not jitter as they change — KPI
  /// values, money, counts, times.
  static const FontFeature tabularFigures = FontFeature.tabularFigures();

  static TextTheme textTheme({
    required Color heading,
    required Color body,
    required Color muted,
  }) {
    TextStyle sans(double size, FontWeight weight, Color color, {double? height}) {
      return GoogleFonts.inter(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );
    }

    return TextTheme(
      // Serif — display and headline slots.
      displayLarge: display(size: 40, color: heading),
      displayMedium: display(size: 34, color: heading),
      displaySmall: display(size: 30, color: heading),
      headlineLarge: display(size: 28, color: heading, height: 1.2),
      headlineMedium: display(size: 26, color: heading, height: 1.2),
      headlineSmall: display(size: 21, color: heading, height: 1.3),
      // AppBar titles and card titles — the smallest size the serif still
      // carries comfortably.
      titleLarge: display(size: 18, color: heading, height: 1.3),

      // Inter — everything functional.
      titleMedium: sans(15, FontWeight.w500, heading, height: 1.35),
      titleSmall: sans(14, FontWeight.w500, heading, height: 1.35),
      bodyLarge: sans(15, FontWeight.w400, heading, height: 1.45),
      bodyMedium: sans(14, FontWeight.w400, body, height: 1.45),
      bodySmall: sans(13, FontWeight.w400, muted, height: 1.4),
      labelLarge: sans(16, FontWeight.w500, heading, height: 1.2),
      labelMedium: sans(13, FontWeight.w400, muted, height: 1.25),
      labelSmall: sans(12, FontWeight.w400, muted, height: 1.2),
    );
  }
}

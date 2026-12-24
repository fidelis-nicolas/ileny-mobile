// Ileny theme for Flutter: colours, text styles and the shared widgets.
// Needs the google_fonts package: flutter pub add google_fonts
//
// MaterialApp(theme: ilenyTheme(Brightness.light), darkTheme: ilenyTheme(Brightness.dark), ...)
// Read a colour anywhere with: context.il.accent

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

@immutable
class IlenyColors extends ThemeExtension<IlenyColors> {
  const IlenyColors({
    required this.ink,
    required this.inkSoft,
    required this.inkMuted,
    required this.surface,
    required this.surfaceSide,
    required this.surfaceTint,
    required this.surfaceActive,
    required this.surfaceHover,
    required this.surfaceRow,
    required this.line,
    required this.lineStrong,
    required this.lineTotal,
    required this.track,
    required this.primary,
    required this.primaryHover,
    required this.accent,
    required this.accentTint,
    required this.ok,
    required this.okStrong,
    required this.leaveBar,
    required this.leaveBarInk,
    required this.attention,
    required this.attentionInk,
    required this.holiday,
    required this.away,
    required this.waiting,
    required this.absentRing,
    required this.onPrimary,
  });

  /// Main text, names, numbers.
  final Color ink;
  /// Menu items, table cells, longer text.
  final Color inkSoft;
  /// Labels, hints, second lines.
  final Color inkMuted;
  /// Page background, inputs.
  final Color surface;
  /// Side menu.
  final Color surfaceSide;
  /// Initials badge, selected row in a list.
  final Color surfaceTint;
  /// Current menu item.
  final Color surfaceActive;
  /// Menu item under the pointer.
  final Color surfaceHover;
  /// Table row under the pointer.
  final Color surfaceRow;
  /// Lines between rows and sections.
  final Color line;
  /// Input and button borders.
  final Color lineStrong;
  /// Line above a total.
  final Color lineTotal;
  /// Empty part of a progress bar.
  final Color track;
  /// Main button, switch that is on.
  final Color primary;
  /// Main button under the pointer.
  final Color primaryHover;
  /// Active tab line, links, done steps, highlighted bar.
  final Color accent;
  /// Selected day.
  final Color accentTint;
  /// Normal: on time, active, signed. Ordinary chart bars.
  final Color ok;
  /// Second green in a split bar.
  final Color okStrong;
  /// Approved leave on the calendar.
  final Color leaveBar;
  /// Text on that bar.
  final Color leaveBarInk;
  /// Needs attention: late, missing, unread. Dots and bars only.
  final Color attention;
  /// The same meaning, as text.
  final Color attentionInk;
  /// Public holiday column.
  final Color holiday;
  /// On leave dot.
  final Color away;
  /// Not started or waiting dot, switch that is off.
  final Color waiting;
  /// Outline of an absent dot.
  final Color absentRing;
  /// Text on the main button.
  final Color onPrimary;

  static const light = IlenyColors(
    ink: Color(0xFF1D1B18),
    inkSoft: Color(0xFF57524A),
    inkMuted: Color(0xFF69645B),
    surface: Color(0xFFFFFFFF),
    surfaceSide: Color(0xFFFAF8F5),
    surfaceTint: Color(0xFFF4F1EC),
    surfaceActive: Color(0xFFEFEBE4),
    surfaceHover: Color(0xFFF0ECE5),
    surfaceRow: Color(0xFFFBFAF7),
    line: Color(0xFFEAE6DF),
    lineStrong: Color(0xFFDDD8CF),
    lineTotal: Color(0xFFA9A296),
    track: Color(0xFFECE8E1),
    primary: Color(0xFF21483A),
    primaryHover: Color(0xFF18372C),
    accent: Color(0xFF21483A),
    accentTint: Color(0xFFEEF3F0),
    ok: Color(0xFFBFCFC6),
    okStrong: Color(0xFF7C9C8D),
    leaveBar: Color(0xFFDFE8E2),
    leaveBarInk: Color(0xFF1F3A30),
    attention: Color(0xFFCC6B40),
    attentionInk: Color(0xFF97431F),
    holiday: Color(0xFFFBF3EE),
    away: Color(0xFFE2DDD3),
    waiting: Color(0xFFBDB6AA),
    absentRing: Color(0xFF8C857A),
    onPrimary: Color(0xFFFFFFFF),
  );

  static const dark = IlenyColors(
    ink: Color(0xFFECEAE4),
    inkSoft: Color(0xFFBDB8AD),
    inkMuted: Color(0xFFA39E94),
    surface: Color(0xFF141614),
    surfaceSide: Color(0xFF181A18),
    surfaceTint: Color(0xFF222522),
    surfaceActive: Color(0xFF282C29),
    surfaceHover: Color(0xFF242825),
    surfaceRow: Color(0xFF191C1A),
    line: Color(0xFF2A2D2A),
    lineStrong: Color(0xFF3B3F3B),
    lineTotal: Color(0xFF6C7069),
    track: Color(0xFF2E322F),
    primary: Color(0xFF2F6552),
    primaryHover: Color(0xFF3A7661),
    accent: Color(0xFF9CC3B0),
    accentTint: Color(0xFF1F3129),
    ok: Color(0xFF547768),
    okStrong: Color(0xFF7FA391),
    leaveBar: Color(0xFF243A31),
    leaveBarInk: Color(0xFFCFE0D6),
    attention: Color(0xFFD9794E),
    attentionInk: Color(0xFFE59A73),
    holiday: Color(0xFF2A201A),
    away: Color(0xFF565A54),
    waiting: Color(0xFF62665F),
    absentRing: Color(0xFF8C8A80),
    onPrimary: Color(0xFFFFFFFF),
  );

  // Colours are fixed sets, so there is nothing to override one at a time.
  @override
  IlenyColors copyWith() => this;

  @override
  IlenyColors lerp(covariant IlenyColors? other, double t) {
    if (other == null) return this;
    return IlenyColors(
      ink: Color.lerp(ink, other.ink, t)!,
      inkSoft: Color.lerp(inkSoft, other.inkSoft, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSide: Color.lerp(surfaceSide, other.surfaceSide, t)!,
      surfaceTint: Color.lerp(surfaceTint, other.surfaceTint, t)!,
      surfaceActive: Color.lerp(surfaceActive, other.surfaceActive, t)!,
      surfaceHover: Color.lerp(surfaceHover, other.surfaceHover, t)!,
      surfaceRow: Color.lerp(surfaceRow, other.surfaceRow, t)!,
      line: Color.lerp(line, other.line, t)!,
      lineStrong: Color.lerp(lineStrong, other.lineStrong, t)!,
      lineTotal: Color.lerp(lineTotal, other.lineTotal, t)!,
      track: Color.lerp(track, other.track, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primaryHover: Color.lerp(primaryHover, other.primaryHover, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentTint: Color.lerp(accentTint, other.accentTint, t)!,
      ok: Color.lerp(ok, other.ok, t)!,
      okStrong: Color.lerp(okStrong, other.okStrong, t)!,
      leaveBar: Color.lerp(leaveBar, other.leaveBar, t)!,
      leaveBarInk: Color.lerp(leaveBarInk, other.leaveBarInk, t)!,
      attention: Color.lerp(attention, other.attention, t)!,
      attentionInk: Color.lerp(attentionInk, other.attentionInk, t)!,
      holiday: Color.lerp(holiday, other.holiday, t)!,
      away: Color.lerp(away, other.away, t)!,
      waiting: Color.lerp(waiting, other.waiting, t)!,
      absentRing: Color.lerp(absentRing, other.absentRing, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
    );
  }
}

extension IlenyContext on BuildContext {
  IlenyColors get il => Theme.of(this).extension<IlenyColors>()!;
}

ThemeData ilenyTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? IlenyColors.dark : IlenyColors.light;
  final base = ThemeData(brightness: brightness, useMaterial3: true);
  final text = GoogleFonts.interTextTheme(base.textTheme).apply(bodyColor: c.ink, displayColor: c.ink);
  OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );
  final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  final buttonText = GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w500);

  return base.copyWith(
    scaffoldBackgroundColor: c.surface,
    colorScheme: ColorScheme.fromSeed(seedColor: c.primary, brightness: brightness).copyWith(
      primary: c.primary,
      onPrimary: c.onPrimary,
      surface: c.surface,
      onSurface: c.ink,
      error: c.attentionInk,
      outline: c.lineStrong,
    ),
    extensions: <ThemeExtension<dynamic>>[c],
    textTheme: text.copyWith(
      headlineMedium: GoogleFonts.fraunces(fontSize: 26, height: 1.2, fontWeight: FontWeight.w500, color: c.ink),
      titleLarge: GoogleFonts.fraunces(fontSize: 21, height: 1.3, fontWeight: FontWeight.w500, color: c.ink),
      titleMedium: GoogleFonts.fraunces(fontSize: 18, height: 1.3, fontWeight: FontWeight.w500, color: c.ink),
      bodyLarge: GoogleFonts.inter(fontSize: 15, height: 1.45, color: c.ink),
      bodyMedium: GoogleFonts.inter(fontSize: 14, height: 1.45, color: c.inkMuted),
      labelSmall: GoogleFonts.inter(fontSize: 12, color: c.inkMuted),
    ),
    dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        foregroundColor: c.ink,
        side: BorderSide(color: c.lineStrong),
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: c.accent,
        textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      hintStyle: TextStyle(color: c.inkMuted),
      enabledBorder: border(c.lineStrong),
      focusedBorder: border(c.accent, 2),
      errorBorder: border(c.attentionInk),
      focusedErrorBorder: border(c.attentionInk, 2),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      elevation: 0,
      backgroundColor: c.surface,
      indicatorColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(size: 22, color: states.contains(WidgetState.selected) ? c.accent : c.inkMuted),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final on = states.contains(WidgetState.selected);
        return GoogleFonts.inter(fontSize: 12, fontWeight: on ? FontWeight.w600 : FontWeight.w400, color: on ? c.accent : c.inkMuted);
      }),
    ),
  );
}

/// Digits of equal width, for every amount, time and count.
const tabular = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);

/// The Ileny mark. Keep its 38 by 29 shape.
class IlenyMark extends StatelessWidget {
  const IlenyMark({super.key, this.width = 38});
  final double width;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(width, width * 29 / 38),
        painter: _MarkPainter(context.il.accent, context.il.attention),
      );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.arch, this.heads);
  final Color arch;
  final Color heads;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 38);
    final path = Path()
      ..moveTo(3.5, 25.5)
      ..lineTo(3.5, 19)
      ..arcToPoint(const Offset(34.5, 19), radius: const Radius.circular(15.5))
      ..lineTo(34.5, 25.5);
    canvas.drawPath(
      path,
      Paint()
        ..color = arch
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.4
        ..strokeCap = StrokeCap.round,
    );
    final dots = Paint()..color = heads;
    canvas.drawCircle(const Offset(12.6, 20.6), 4.4, dots);
    canvas.drawCircle(const Offset(25.4, 20.6), 4.4, dots);
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.arch != arch || old.heads != heads;
}

/// The clock-in control on the home screen, shaped like the arch.
/// [time] comes from the server, not the phone.
class ClockButton extends StatelessWidget {
  const ClockButton({super.key, required this.time, required this.label, required this.onPressed, this.active = true});
  final String time;
  final String label;

  /// Null while the request is being sent, or when clocking in is not allowed here.
  final VoidCallback? onPressed;

  /// True when the next step is to clock in. False once clocked in.
  final bool active;

  @override
  Widget build(BuildContext context) {
    final c = context.il;
    final ink = active ? c.onPrimary : c.ink;
    return SizedBox(
      width: 212,
      height: 196,
      child: Material(
        color: active ? c.primary : c.surfaceTint,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          side: active ? BorderSide.none : BorderSide(color: c.lineStrong),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(106), bottom: Radius.circular(28)),
        ),
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.only(top: 22),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(time, style: tabular.copyWith(fontSize: 38, height: 1.1, fontWeight: FontWeight.w500, letterSpacing: -1.1, color: ink)),
                const SizedBox(height: 4),
                Text(label, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: ink)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum IlenyStatus { ok, attention, waiting, away, absent }

/// A dot and a word. Never show the dot without the word.
class StatusLabel extends StatelessWidget {
  const StatusLabel(this.text, {super.key, this.status = IlenyStatus.ok});
  final String text;
  final IlenyStatus status;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [StatusDot(status), const SizedBox(width: 8), Flexible(child: Text(text))],
      );
}

class StatusDot extends StatelessWidget {
  const StatusDot(this.status, {super.key});
  final IlenyStatus status;

  @override
  Widget build(BuildContext context) {
    final c = context.il;
    final absent = status == IlenyStatus.absent;
    final fill = switch (status) {
      IlenyStatus.ok => c.ok,
      IlenyStatus.attention => c.attention,
      IlenyStatus.waiting => c.waiting,
      IlenyStatus.away => c.away,
      IlenyStatus.absent => Colors.transparent,
    };
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(shape: BoxShape.circle, color: fill, border: absent ? Border.all(color: c.absentRing, width: 1.5) : null),
    );
  }
}

/// A heading on a line, with an optional link on the right.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 40),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.il.line))),
        child: Row(
          children: [
            Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
            ?trailing,
          ],
        ),
      );
}

/// One line in a list. Give it [onTap] only if it opens something.
class IlenyRow extends StatelessWidget {
  const IlenyRow({super.key, required this.title, this.subtitle, this.status, this.value, this.onTap});
  final String title;
  final String? subtitle;
  final IlenyStatus? status;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.il;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
        child: Row(
          children: [
            if (status != null) ...[StatusDot(status!), const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: c.ink)),
                  if (subtitle != null) Text(subtitle!, style: TextStyle(fontSize: 14, color: c.inkMuted)),
                ],
              ),
            ),
            if (value != null) Padding(padding: const EdgeInsets.only(left: 12), child: Text(value!, style: tabular.copyWith(fontSize: 15, color: c.ink))),
            if (onTap != null) Padding(padding: const EdgeInsets.only(left: 12), child: Icon(Icons.chevron_right, size: 20, color: c.absentRing)),
          ],
        ),
      ),
    );
  }
}

/// Days left, as a thin bar with the numbers above it.
class BalanceBar extends StatelessWidget {
  const BalanceBar({super.key, required this.label, required this.left, required this.total});
  final String label;
  final int left;
  final int total;

  @override
  Widget build(BuildContext context) {
    final c = context.il;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500))),
              Text('$left of $total left', style: tabular.copyWith(fontSize: 15, color: c.inkMuted)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(minHeight: 4, value: total == 0 ? 0 : left / total, color: c.accent, backgroundColor: c.track),
          ),
        ],
      ),
    );
  }
}

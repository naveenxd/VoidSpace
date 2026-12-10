import 'package:flutter/material.dart';

/// Colour roles. Black and white do the work; [mark] is a highlighter and
/// only ever means "this is the one": a search match, a selection, the
/// thing you just kept.
@immutable
class Vs extends ThemeExtension<Vs> {
  const Vs({
    required this.paper,
    required this.ink,
    required this.grey,
    required this.faint,
    required this.mark,
    required this.markInk,
    required this.wash,
    required this.danger,
    required this.isDark,
  });

  /// Ground, primary text, secondary text, disabled text and the odd rule.
  final Color paper, ink, grey, faint;

  /// Highlighter, the text that sits on it, and the row-sized wash of it.
  final Color mark, markInk, wash;
  final Color danger;
  final bool isDark;

  static const day = Vs(
    paper: Color(0xFFFFFFFF),
    ink: Color(0xFF000000),
    grey: Color(0xFF6F6F6F),
    faint: Color(0xFFBDBDBD),
    mark: Color(0xFFFFE94D),
    markInk: Color(0xFF000000),
    wash: Color(0xFFFFF4A8),
    danger: Color(0xFFC8102E),
    isDark: false,
  );

  static const night = Vs(
    paper: Color(0xFF000000),
    ink: Color(0xFFFFFFFF),
    grey: Color(0xFF8F8F8F),
    faint: Color(0xFF474747),
    mark: Color(0xFFFFE14D),
    markInk: Color(0xFF000000),
    wash: Color(0xFF3B3510),
    danger: Color(0xFFFF6B6B),
    isDark: true,
  );

  static Vs of(BuildContext context) => Theme.of(context).extension<Vs>() ?? day;

  @override
  Vs copyWith() => this;

  @override
  Vs lerp(ThemeExtension<Vs>? other, double t) {
    if (other is! Vs) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return Vs(
      paper: l(paper, other.paper),
      ink: l(ink, other.ink),
      grey: l(grey, other.grey),
      faint: l(faint, other.faint),
      mark: l(mark, other.mark),
      markInk: l(markInk, other.markInk),
      wash: l(wash, other.wash),
      danger: l(danger, other.danger),
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

/// Layout constants. Every screen hangs its labels in a fixed left column
/// (day, time, field name, match reason) and sets content to its right.
class VsGrid {
  VsGrid._();
  static const margin = 20.0;
  static const label = 60.0;
  static const gap = 14.0;
  static const content = margin + label + gap;
}

/// One face, Instrument Sans, five sizes (12.5 / 15 / 17 / 22 / 30) and three
/// weights. Numbers that line up use tabular figures.
class VsType {
  VsType._();
  static const family = 'Instrument';
  static const _tnum = [FontFeature.tabularFigures()];

  static TextStyle _s(double size, double height, FontWeight w, Color c, [double ls = 0]) =>
      TextStyle(fontFamily: family, fontSize: size, height: height, fontWeight: w, letterSpacing: ls, color: c);

  /// Record title on an item page.
  static TextStyle display(Color c) => _s(30, 1.12, FontWeight.w600, c, -0.6);

  /// The find-or-keep field.
  static TextStyle field(Color c) => _s(22, 1.3, FontWeight.w500, c, -0.25);

  /// Item titles in lists, sheet titles.
  static TextStyle title(Color c) => _s(17, 1.3, FontWeight.w500, c, -0.1);

  /// Long text: notes, summaries.
  static TextStyle reading(Color c) => _s(17, 1.55, FontWeight.w400, c);

  static TextStyle body(Color c) => _s(15, 1.45, FontWeight.w400, c);

  /// Tappable words.
  static TextStyle word(Color c) => _s(15, 1.2, FontWeight.w600, c);

  /// Hanging labels, metadata, counts.
  static TextStyle small(Color c) => _s(12.5, 1.35, FontWeight.w500, c).copyWith(fontFeatures: _tnum);
  static TextStyle smallStrong(Color c) => _s(12.5, 1.35, FontWeight.w600, c).copyWith(fontFeatures: _tnum);
}

class _FadeTransitions extends PageTransitionsBuilder {
  const _FadeTransitions();

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    final a = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    return FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.015), end: Offset.zero).animate(a),
        child: child,
      ),
    );
  }
}

ThemeData buildVsTheme(Brightness b) {
  final vs = b == Brightness.dark ? Vs.night : Vs.day;
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF808080),
    brightness: b,
    dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
  ).copyWith(primary: vs.ink, onPrimary: vs.paper, secondary: vs.ink, surface: vs.paper, onSurface: vs.ink, surfaceTint: Colors.transparent, error: vs.danger);
  const fade = _FadeTransitions();
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    scaffoldBackgroundColor: vs.paper,
    canvasColor: vs.paper,
    fontFamily: VsType.family,
    extensions: [vs],
    splashFactory: NoSplash.splashFactory,
    highlightColor: vs.ink.withValues(alpha: 0.06),
    hoverColor: vs.ink.withValues(alpha: 0.04),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: vs.ink,
      selectionColor: vs.mark.withValues(alpha: vs.isDark ? 0.45 : 0.9),
      selectionHandleColor: vs.ink,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: vs.ink, linearTrackColor: vs.faint.withValues(alpha: 0.4)),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: vs.paper,
      modalBackgroundColor: vs.paper,
      elevation: 0,
      modalElevation: 0,
      shape: const RoundedRectangleBorder(),
      showDragHandle: false,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: vs.ink,
      contentTextStyle: VsType.body(vs.paper),
      behavior: SnackBarBehavior.fixed,
      elevation: 0,
      shape: const RoundedRectangleBorder(),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: fade, TargetPlatform.iOS: fade, TargetPlatform.linux: fade, TargetPlatform.macOS: fade, TargetPlatform.windows: fade},
    ),
  );
}

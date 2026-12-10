import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// Colour roles. One action colour (signal); kind hues only mark kinds.
@immutable
class Vs extends ThemeExtension<Vs> {
  const Vs({
    required this.ground,
    required this.sheet,
    required this.sunk,
    required this.ink,
    required this.slate,
    required this.faint,
    required this.rule,
    required this.signal,
    required this.onSignal,
    required this.signalWash,
    required this.danger,
    required this.link,
    required this.note,
    required this.image,
    required this.file,
    required this.isDark,
  });

  final Color ground, sheet, sunk, ink, slate, faint, rule;
  final Color signal, onSignal, signalWash, danger;
  final Color link, note, image, file;
  final bool isDark;

  static const mist = Vs(
    ground: Color(0xFFEEEDF3),
    sheet: Color(0xFFFFFFFF),
    sunk: Color(0xFFE3E1EC),
    ink: Color(0xFF1D1A2B),
    slate: Color(0xFF5C5871),
    faint: Color(0xFF8B87A0),
    rule: Color(0xFFDAD7E4),
    signal: Color(0xFF4A36F5),
    onSignal: Color(0xFFFFFFFF),
    signalWash: Color(0xFFE6E2FF),
    danger: Color(0xFFC2352B),
    link: Color(0xFF1F7A8C),
    note: Color(0xFFB0670C),
    image: Color(0xFFB8436A),
    file: Color(0xFF55743A),
    isDark: false,
  );

  static const night = Vs(
    ground: Color(0xFF16141F),
    sheet: Color(0xFF211E2E),
    sunk: Color(0xFF1B1927),
    ink: Color(0xFFECEAF4),
    slate: Color(0xFFA9A5BC),
    faint: Color(0xFF7D7992),
    rule: Color(0xFF332F45),
    signal: Color(0xFF9A8CFF),
    onSignal: Color(0xFF16141F),
    signalWash: Color(0xFF2C2752),
    danger: Color(0xFFFF8A7E),
    link: Color(0xFF5FB7C9),
    note: Color(0xFFE3A04A),
    image: Color(0xFFE57A9C),
    file: Color(0xFF9CC070),
    isDark: true,
  );

  static Vs of(BuildContext context) => Theme.of(context).extension<Vs>() ?? mist;

  @override
  Vs copyWith() => this;

  @override
  Vs lerp(ThemeExtension<Vs>? other, double t) {
    if (other is! Vs) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return Vs(
      ground: l(ground, other.ground),
      sheet: l(sheet, other.sheet),
      sunk: l(sunk, other.sunk),
      ink: l(ink, other.ink),
      slate: l(slate, other.slate),
      faint: l(faint, other.faint),
      rule: l(rule, other.rule),
      signal: l(signal, other.signal),
      onSignal: l(onSignal, other.onSignal),
      signalWash: l(signalWash, other.signalWash),
      danger: l(danger, other.danger),
      link: l(link, other.link),
      note: l(note, other.note),
      image: l(image, other.image),
      file: l(file, other.file),
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

/// Type scale. Bricolage Grotesque speaks (titles, days), Instrument Sans reads.
class VsType {
  VsType._();
  static const display = 'Bricolage';
  static const text = 'Instrument';

  static TextStyle hero(Color c) =>
      TextStyle(fontFamily: display, fontSize: 38, height: 1.02, fontWeight: FontWeight.w800, letterSpacing: -1.2, color: c);
  static TextStyle title(Color c) =>
      TextStyle(fontFamily: display, fontSize: 28, height: 1.08, fontWeight: FontWeight.w700, letterSpacing: -0.7, color: c);
  static TextStyle day(Color c) =>
      TextStyle(fontFamily: display, fontSize: 22, height: 1.1, fontWeight: FontWeight.w700, letterSpacing: -0.4, color: c);
  static TextStyle itemTitle(Color c) =>
      TextStyle(fontFamily: display, fontSize: 17.5, height: 1.22, fontWeight: FontWeight.w600, letterSpacing: -0.2, color: c);
  static TextStyle body(Color c) => TextStyle(fontFamily: text, fontSize: 16, height: 1.5, fontWeight: FontWeight.w400, color: c);
  static TextStyle reading(Color c) => TextStyle(fontFamily: text, fontSize: 17, height: 1.62, fontWeight: FontWeight.w400, color: c);
  static TextStyle small(Color c) => TextStyle(fontFamily: text, fontSize: 14, height: 1.4, fontWeight: FontWeight.w400, color: c);
  static TextStyle label(Color c) => TextStyle(fontFamily: text, fontSize: 14, height: 1.2, fontWeight: FontWeight.w600, color: c);
  static TextStyle meta(Color c) => TextStyle(fontFamily: text, fontSize: 12.5, height: 1.3, fontWeight: FontWeight.w500, color: c);
  static TextStyle count(Color c) =>
      TextStyle(fontFamily: display, fontSize: 30, height: 1, fontWeight: FontWeight.w700, letterSpacing: -0.8, color: c);
}

ThemeData buildVsTheme(Brightness b) {
  final vs = b == Brightness.dark ? Vs.night : Vs.mist;
  final scheme = ColorScheme.fromSeed(seedColor: vs.signal, brightness: b).copyWith(
    primary: vs.signal,
    onPrimary: vs.onSignal,
    surface: vs.sheet,
    onSurface: vs.ink,
    error: vs.danger,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    scaffoldBackgroundColor: vs.ground,
    fontFamily: VsType.text,
    extensions: [vs],
    splashFactory: InkSparkle.splashFactory,
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: vs.signal,
      selectionColor: vs.signal.withValues(alpha: 0.25),
      selectionHandleColor: vs.signal,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? vs.onSignal : vs.faint),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? vs.signal : vs.sunk),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? vs.signal : vs.rule),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: vs.signal, linearTrackColor: vs.sunk),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Colors.transparent, elevation: 0),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
    }),
  );
}

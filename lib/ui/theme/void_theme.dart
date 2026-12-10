import 'package:flutter/material.dart';

/// Design tokens. "Deep sea ledger": ink-teal ground, bone text, one saffron accent.
class VoidTheme {
  final Color bgPrimary;
  final Color bgCard;
  final Color bgRaised;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color textMuted;
  final Color borderSubtle;
  final Color borderMedium;
  final Color accent;
  final Color onAccent;
  final Brightness brightness;

  const VoidTheme({
    required this.bgPrimary,
    required this.bgCard,
    required this.bgRaised,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textMuted,
    required this.borderSubtle,
    required this.borderMedium,
    required this.accent,
    required this.onAccent,
    required this.brightness,
  });

  static VoidTheme of(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return brightness == Brightness.dark ? dark : light;
  }

  /// Supporting hues, kept to the same saturation family as the saffron accent.
  static const Color sea = Color(0xFF5FD3C4);
  static const Color sky = Color(0xFF7DB9FF);
  static const Color coral = Color(0xFFFF7A6B);

  static const Color _bone = Color(0xFFEAF5F1);

  static final VoidTheme dark = VoidTheme(
    bgPrimary: const Color(0xFF0C2226),
    bgCard: const Color(0xFF123238),
    bgRaised: const Color(0xFF1A424A),
    textPrimary: _bone,
    textSecondary: _bone.withValues(alpha: 0.74),
    textTertiary: _bone.withValues(alpha: 0.5),
    textMuted: _bone.withValues(alpha: 0.3),
    borderSubtle: _bone.withValues(alpha: 0.09),
    borderMedium: _bone.withValues(alpha: 0.16),
    accent: const Color(0xFFFFC23D),
    onAccent: const Color(0xFF1B1400),
    brightness: Brightness.dark,
  );

  static const Color _ink = Color(0xFF0C2226);

  static final VoidTheme light = VoidTheme(
    bgPrimary: const Color(0xFFE9F0ED),
    bgCard: const Color(0xFFF8FBFA),
    bgRaised: const Color(0xFFFFFFFF),
    textPrimary: _ink,
    textSecondary: _ink.withValues(alpha: 0.74),
    textTertiary: _ink.withValues(alpha: 0.5),
    textMuted: _ink.withValues(alpha: 0.3),
    borderSubtle: _ink.withValues(alpha: 0.09),
    borderMedium: _ink.withValues(alpha: 0.16),
    accent: const Color(0xFFE8A200),
    onAccent: const Color(0xFF1B1400),
    brightness: Brightness.light,
  );
}

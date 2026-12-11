import 'package:flutter/material.dart';
import '../theme/void_theme.dart';
import 'tactile_pressable.dart';

/// Crisp Nothing OS matte surface with 1.5px hardware border.
class NothingCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final bool selected;
  final Color? color;
  final bool showDotGrid;

  const NothingCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 16,
    this.selected = false,
    this.color,
    this.showDotGrid = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: color ?? theme.bgCard,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: selected ? theme.accent : theme.borderSubtle,
          width: selected ? 1.8 : 1.2,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - 1),
        child: CustomPaint(
          painter: showDotGrid
              ? _DotGridPainter(
                  color: theme.textPrimary.withValues(
                    alpha: theme.isDark ? 0.06 : 0.05,
                  ),
                )
              : null,
          child: padding != null ? Padding(padding: padding!, child: child) : child,
        ),
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  final Color color;
  _DotGridPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const step = 12.0;
    for (double y = 8; y < size.height; y += step) {
      for (double x = 8; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 0.85, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Signature Nothing OS circular hardware button.
class NothingCircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final bool active;
  final double size;

  const NothingCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.active = false,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);
    final btn = TactilePressable(
      onTap: onTap,
      pressedScale: 0.92,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active ? theme.textPrimary : theme.bgCard,
          border: Border.all(
            color: active ? theme.textPrimary : theme.borderMedium,
            width: 1.5,
          ),
        ),
        child: Icon(
          icon,
          size: size * 0.48,
          color: active ? theme.bgPrimary : theme.textPrimary,
        ),
      ),
    );
    return tooltip != null ? Tooltip(message: tooltip!, child: btn) : btn;
  }
}

/// Signature Nothing OS Segmented Progress Bar (square-ended blocks, 2px gaps).
class NothingSegmentedBar extends StatelessWidget {
  final double progress;
  final int segments;
  final double height;
  final Color? fillColor;

  const NothingSegmentedBar({
    super.key,
    required this.progress,
    this.segments = 20,
    this.height = 10,
    this.fillColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);
    final clamped = progress.clamp(0.0, 1.0);
    final filledCount = (clamped * segments).round();
    final activeColor = fillColor ?? theme.textPrimary;
    final emptyColor = theme.borderSubtle;

    return Row(
      children: List.generate(segments, (index) {
        final isFilled = index < filledCount;
        return Expanded(
          child: Container(
            height: height,
            margin: EdgeInsets.only(right: index < segments - 1 ? 2 : 0),
            color: isFilled ? activeColor : emptyColor,
          ),
        );
      }),
    );
  }
}

/// Dotted matrix horizontal divider (Nothing OS hardware aesthetic).
class NothingDotDivider extends StatelessWidget {
  final double height;
  final Color? color;

  const NothingDotDivider({super.key, this.height = 1, this.color});

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);
    return SizedBox(
      height: height + 6,
      width: double.infinity,
      child: CustomPaint(
        painter: _DotLinePainter(color: color ?? theme.borderMedium),
      ),
    );
  }
}

class _DotLinePainter extends CustomPainter {
  final Color color;
  _DotLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const step = 6.0;
    final y = size.height / 2;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawCircle(Offset(x, y), 0.9, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DotLinePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Authentic 5x7 LED dot-matrix text renderer (Nothing OS Ndot style).
class NothingDotMatrixText extends StatelessWidget {
  final String text;
  final double dotSize;
  final double dotSpacing;
  final double charSpacing;
  final Color? color;

  const NothingDotMatrixText(
    this.text, {
    super.key,
    this.dotSize = 2.4,
    this.dotSpacing = 0.9,
    this.charSpacing = 4.0,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);
    final upper = text.toUpperCase();
    final step = dotSize + dotSpacing;
    final charWidth = 5 * step - dotSpacing;
    final totalWidth = upper.isEmpty
        ? 0.0
        : upper.length * charWidth + (upper.length - 1) * charSpacing;
    final totalHeight = 7 * step - dotSpacing;

    return Semantics(
      label: text,
      child: CustomPaint(
        size: Size(totalWidth, totalHeight),
        painter: _DotMatrixPainter(
          text: upper,
          dotSize: dotSize,
          step: step,
          charWidth: charWidth,
          charSpacing: charSpacing,
          color: color ?? theme.textPrimary,
        ),
      ),
    );
  }
}

class _DotMatrixPainter extends CustomPainter {
  final String text;
  final double dotSize;
  final double step;
  final double charWidth;
  final double charSpacing;
  final Color color;

  _DotMatrixPainter({
    required this.text,
    required this.dotSize,
    required this.step,
    required this.charWidth,
    required this.charSpacing,
    required this.color,
  });

  static const Map<String, List<int>> _glyphs = {
    'A': [0x0E, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
    'B': [0x1E, 0x11, 0x11, 0x1E, 0x11, 0x11, 0x1E],
    'C': [0x0E, 0x11, 0x10, 0x10, 0x10, 0x11, 0x0E],
    'D': [0x1E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x1E],
    'E': [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x1F],
    'F': [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x10],
    'G': [0x0E, 0x11, 0x10, 0x17, 0x11, 0x11, 0x0F],
    'H': [0x11, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
    'I': [0x0E, 0x04, 0x04, 0x04, 0x04, 0x04, 0x0E],
    'J': [0x07, 0x02, 0x02, 0x02, 0x12, 0x12, 0x0C],
    'K': [0x11, 0x12, 0x14, 0x18, 0x14, 0x12, 0x11],
    'L': [0x10, 0x10, 0x10, 0x10, 0x10, 0x10, 0x1F],
    'M': [0x11, 0x1B, 0x15, 0x15, 0x11, 0x11, 0x11],
    'N': [0x11, 0x19, 0x15, 0x13, 0x11, 0x11, 0x11],
    'O': [0x0E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
    'P': [0x1E, 0x11, 0x11, 0x1E, 0x10, 0x10, 0x10],
    'Q': [0x0E, 0x11, 0x11, 0x11, 0x15, 0x12, 0x0D],
    'R': [0x1E, 0x11, 0x11, 0x1E, 0x14, 0x12, 0x11],
    'S': [0x0F, 0x10, 0x10, 0x0E, 0x01, 0x01, 0x1E],
    'T': [0x1F, 0x04, 0x04, 0x04, 0x04, 0x04, 0x04],
    'U': [0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
    'V': [0x11, 0x11, 0x11, 0x11, 0x11, 0x0A, 0x04],
    'W': [0x11, 0x11, 0x11, 0x15, 0x15, 0x1B, 0x11],
    'X': [0x11, 0x11, 0x0A, 0x04, 0x0A, 0x11, 0x11],
    'Y': [0x11, 0x11, 0x0A, 0x04, 0x04, 0x04, 0x04],
    'Z': [0x1F, 0x01, 0x02, 0x04, 0x08, 0x10, 0x1F],
    '0': [0x0E, 0x11, 0x13, 0x15, 0x19, 0x11, 0x0E],
    '1': [0x04, 0x0C, 0x04, 0x04, 0x04, 0x04, 0x0E],
    '2': [0x0E, 0x11, 0x01, 0x02, 0x04, 0x08, 0x1F],
    '3': [0x1E, 0x01, 0x01, 0x0E, 0x01, 0x01, 0x1E],
    '4': [0x02, 0x06, 0x0A, 0x12, 0x1F, 0x02, 0x02],
    '5': [0x1F, 0x10, 0x1E, 0x01, 0x01, 0x11, 0x0E],
    '6': [0x06, 0x08, 0x10, 0x1E, 0x11, 0x11, 0x0E],
    '7': [0x1F, 0x01, 0x02, 0x04, 0x08, 0x08, 0x08],
    '8': [0x0E, 0x11, 0x11, 0x0E, 0x11, 0x11, 0x0E],
    '9': [0x0E, 0x11, 0x11, 0x0F, 0x01, 0x02, 0x0C],
    ' ': [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00],
    '.': [0x00, 0x00, 0x00, 0x00, 0x00, 0x0C, 0x0C],
    ':': [0x00, 0x0C, 0x0C, 0x00, 0x0C, 0x0C, 0x00],
    '-': [0x00, 0x00, 0x00, 0x1F, 0x00, 0x00, 0x00],
    '/': [0x01, 0x01, 0x02, 0x04, 0x08, 0x10, 0x10],
  };

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final radius = dotSize / 2;

    for (int i = 0; i < text.length; i++) {
      final glyph = _glyphs[text[i]] ?? _glyphs[' ']!;
      final baseX = i * (charWidth + charSpacing);
      for (int row = 0; row < 7; row++) {
        final bits = glyph[row];
        for (int col = 0; col < 5; col++) {
          if ((bits & (1 << (4 - col))) != 0) {
            final cx = baseX + col * step + radius;
            final cy = row * step + radius;
            canvas.drawCircle(Offset(cx, cy), radius, paint);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotMatrixPainter oldDelegate) =>
      oldDelegate.text != text ||
      oldDelegate.color != color ||
      oldDelegate.dotSize != dotSize;
}

import 'package:flutter/material.dart';
import '../theme/void_theme.dart';
import 'tactile_pressable.dart';

/// Crisp Nothing OS matte surface with 1px hairline border and zero shadows.
class NothingCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final bool selected;
  final Color? color;

  const NothingCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 18,
    this.selected = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? theme.bgCard,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: selected ? theme.accent : theme.borderSubtle,
          width: selected ? 1.5 : 1.0,
        ),
      ),
      child: child,
    );
  }
}

/// Signature Nothing OS circular hardware button with 1px border.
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
    this.size = 40,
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
            color: active ? theme.textPrimary : theme.borderSubtle,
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
        painter: _DotLinePainter(
          color: color ?? theme.borderMedium,
        ),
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

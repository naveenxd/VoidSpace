import 'package:flutter/material.dart';
import '../theme/void_theme.dart';

/// Ambient spatial mesh glow behind the VoidSpace canvas.
class SpatialBackdrop extends StatelessWidget {
  final Widget child;

  const SpatialBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);

    return Stack(
      children: [
        Container(color: theme.bgPrimary),
        Positioned(
          top: -110,
          left: -80,
          child: IgnorePointer(
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    theme.accent.withValues(alpha: theme.isDark ? 0.16 : 0.10),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 180,
          right: -120,
          child: IgnorePointer(
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    theme.accentSecondary
                        .withValues(alpha: theme.isDark ? 0.14 : 0.08),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Spatial bento surface with subtle linear sheen and specular border.
class SpatialBentoSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final Color? glowColor;
  final bool selected;

  const SpatialBentoSurface({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 22,
    this.glowColor,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);
    final borderColor = selected
        ? theme.accent
        : (glowColor?.withValues(alpha: 0.35) ?? theme.borderSubtle);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: theme.isDark
              ? [
                  theme.bgElevated.withValues(alpha: 0.92),
                  theme.bgCard.withValues(alpha: 0.88),
                ]
              : [
                  Colors.white,
                  theme.bgSurface.withValues(alpha: 0.65),
                ],
        ),
        border: Border.all(
          color: borderColor,
          width: selected ? 1.6 : 1.0,
        ),
      ),
      child: child,
    );
  }
}

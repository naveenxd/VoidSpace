import 'dart:math' as math;
import 'package:flutter/material.dart';

// Rotating ring painter
class RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  
  RingPainter({required this.progress, required this.color});
  
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 4;
    
    // Background ring
    final bgPaint = Paint()
      ..color = color.withValues(alpha: 0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(center, radius, bgPaint);
    
    // Accent dots
    final dotPaint = Paint()
      ..color = color.withValues(alpha: 0.3)
      ..style = PaintingStyle.fill;
    
    for (int i = 0; i < 4; i++) {
      final angle = (i * math.pi / 2);
      final x = center.dx + radius * math.cos(angle);
      final y = center.dy + radius * math.sin(angle);
      canvas.drawCircle(Offset(x, y), 2, dotPaint);
    }
    
    // Progress arc
    if (progress > 0) {
      final progressPaint = Paint()
        ..color = color.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        progressPaint,
      );
    }
  }
  
  @override
  bool shouldRepaint(covariant RingPainter oldDelegate) => 
      oldDelegate.progress != progress;
}

// Subtle grid background painter
class GridPainter extends CustomPainter {
  final double rotation;
  final double opacity;
  final Color color;
  
  GridPainter({required this.rotation, required this.opacity, required this.color});
  
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(rotation);
    canvas.translate(-size.width / 2, -size.height / 2);
    
    final paint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..strokeWidth = 0.5;
    
    const spacing = 60.0;
    for (double i = -spacing; i < size.width + spacing; i += spacing) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), paint);
    }
    for (double i = -spacing; i < size.height + spacing; i += spacing) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), paint);
    }
    
    canvas.restore();
  }
  
  @override
  bool shouldRepaint(covariant GridPainter oldDelegate) => 
      oldDelegate.rotation != rotation || oldDelegate.opacity != opacity;
}
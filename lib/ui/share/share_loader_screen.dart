import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../data/models/void_item.dart';
import '../../data/stores/void_store.dart';
import '../../services/ai_service.dart';
import '../../services/embedding_service.dart';
import '../../services/haptic_service.dart';
import '../../services/link_metadata_service.dart';
import '../../services/share_bridge.dart';
import '../theme/void_theme.dart';
import '../widgets/nothing_widgets.dart';

class ShareLoaderScreen extends StatefulWidget {
  const ShareLoaderScreen({super.key});

  @override
  State<ShareLoaderScreen> createState() => _ShareLoaderScreenState();
}

class _ShareLoaderScreenState extends State<ShareLoaderScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _orbController;
  String _status = 'CAPTURING';
  bool _done = false;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    _orbController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _processShare();
  }

  @override
  void dispose() {
    _orbController.dispose();
    super.dispose();
  }

  Future<void> _processShare() async {
    try {
      await VoidStore.init();
      try {
        await EmbeddingService.init();
      } catch (_) {}

      final sharedText = await ShareBridge.getSharedText();
      final sharedFile = await ShareBridge.getSharedFile();

      VoidItem? item;
      if (sharedFile != null) {
        final mime = sharedFile.mimeType ?? '';
        final type = mime.startsWith('image/')
            ? 'image'
            : (mime == 'application/pdf' ? 'pdf' : 'document');
        item = VoidItem(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          type: type,
          content: sharedFile.path,
          title: sharedFile.path.split('/').last,
          summary: 'Shared $type',
          createdAt: DateTime.now(),
          tags: [type],
        );
      } else if (sharedText != null && sharedText.trim().isNotEmpty) {
        final text = sharedText.trim();
        final isLink =
            text.startsWith('http://') || text.startsWith('https://');
        if (isLink) {
          try {
            item = await LinkMetadataService.fetch(text)
                .timeout(const Duration(seconds: 15));
          } catch (_) {
            item = VoidItem.fallback(text, type: 'link');
          }
        } else {
          try {
            final ai = await AIService.analyze(text.split('\n').first, text)
                .timeout(const Duration(seconds: 15));
            item = VoidItem(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              type: 'note',
              content: text,
              title: ai.title,
              summary: ai.summary,
              tldr: ai.tldr,
              createdAt: DateTime.now(),
              tags: ai.tags,
              embedding: ai.embedding,
            );
          } catch (_) {
            item = VoidItem.fallback(text, type: 'note');
          }
        }
      }

      if (item != null) {
        await VoidStore.add(item);
        HapticService.success();
        if (mounted) {
          _orbController.stop();
          setState(() {
            _done = true;
            _status = 'SAVED';
          });
        }
      } else {
        if (mounted) {
          _orbController.stop();
          setState(() {
            _isError = true;
            _status = 'EMPTY';
          });
        }
      }
    } on DuplicateItemException {
      if (mounted) {
        _orbController.stop();
        setState(() {
          _done = true;
          _status = 'EXISTS';
        });
      }
    } catch (_) {
      if (mounted) {
        _orbController.stop();
        setState(() {
          _isError = true;
          _status = 'FAILED';
        });
      }
    }

    await Future.delayed(const Duration(milliseconds: 900));
    await ShareBridge.close();
  }

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);

    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: 0.8),
      body: Center(
        child: Container(
          width: 240,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          decoration: BoxDecoration(
            color: theme.bgCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.borderMedium),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _orbController,
                builder: (context, _) {
                  return CustomPaint(
                    size: const Size(68, 68),
                    painter: _NothingDotOrbPainter(
                      progress: _orbController.value,
                      done: _done,
                      isError: _isError,
                      baseColor: theme.textPrimary,
                      mutedColor: theme.borderMedium,
                      accentColor: theme.accent,
                    ),
                  );
                },
              ),
              const SizedBox(height: 22),
              NothingDotMatrixText(
                _status,
                dotSize: 2.0,
                dotSpacing: 0.8,
                charSpacing: 3.0,
                color: _isError ? theme.accent : theme.textPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 16-dot Nothing OS LED orbital ring with sweeping tail & Nothing Red active head.
class _NothingDotOrbPainter extends CustomPainter {
  final double progress;
  final bool done;
  final bool isError;
  final Color baseColor;
  final Color mutedColor;
  final Color accentColor;

  _NothingDotOrbPainter({
    required this.progress,
    required this.done,
    required this.isError,
    required this.baseColor,
    required this.mutedColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;
    const dotCount = 16;

    if (done || isError) {
      final dotPaint = Paint()..color = isError ? accentColor : baseColor;
      for (int i = 0; i < dotCount; i++) {
        final angle = (2 * math.pi * i) / dotCount - math.pi / 2;
        final pos = Offset(
          center.dx + radius * math.cos(angle),
          center.dy + radius * math.sin(angle),
        );
        canvas.drawCircle(pos, 2.4, dotPaint);
      }
      canvas.drawCircle(
        center,
        4.5,
        Paint()..color = isError ? accentColor : baseColor,
      );
      return;
    }

    final headIndex = (progress * dotCount) % dotCount;
    for (int i = 0; i < dotCount; i++) {
      final angle = (2 * math.pi * i) / dotCount - math.pi / 2;
      final pos = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );

      // Distance behind head along the ring
      final dist = (headIndex - i + dotCount) % dotCount;
      if (dist < 1.0) {
        canvas.drawCircle(pos, 3.2, Paint()..color = accentColor);
      } else if (dist < 5.0) {
        final alpha = 1.0 - (dist / 5.0) * 0.75;
        canvas.drawCircle(
          pos,
          2.5,
          Paint()..color = baseColor.withValues(alpha: alpha),
        );
      } else {
        canvas.drawCircle(pos, 1.8, Paint()..color = mutedColor);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _NothingDotOrbPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.done != done ||
      oldDelegate.isError != isError;
}

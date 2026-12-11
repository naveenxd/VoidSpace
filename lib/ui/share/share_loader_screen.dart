import 'package:flutter/material.dart';
import '../../data/models/void_item.dart';
import '../../data/stores/void_store.dart';
import '../../services/ai_service.dart';
import '../../services/embedding_service.dart';
import '../../services/haptic_service.dart';
import '../../services/link_metadata_service.dart';
import '../../services/share_bridge.dart';
import '../theme/void_theme.dart';

class ShareLoaderScreen extends StatefulWidget {
  const ShareLoaderScreen({super.key});

  @override
  State<ShareLoaderScreen> createState() => _ShareLoaderScreenState();
}

class _ShareLoaderScreenState extends State<ShareLoaderScreen> {
  String _status = 'Capturing to VoidSpace...';
  bool _done = false;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    _processShare();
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
        final isLink = text.startsWith('http://') || text.startsWith('https://');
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
          setState(() {
            _done = true;
            _status = 'Saved to Vault';
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _isError = true;
            _status = 'Nothing to save';
          });
        }
      }
    } on DuplicateItemException {
      if (mounted) {
        setState(() {
          _done = true;
          _status = 'Already in Vault';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isError = true;
          _status = 'Capture failed';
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
      backgroundColor: Colors.black.withValues(alpha: 0.65),
      body: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 36),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
          decoration: BoxDecoration(
            color: theme.bgCard,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: theme.borderMedium),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_done)
                Icon(Icons.check_circle_rounded, color: theme.accent, size: 24)
              else if (_isError)
                Icon(Icons.error_outline_rounded, color: theme.danger, size: 24)
              else
                SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: theme.accent,
                  ),
                ),
              const SizedBox(width: 14),
              Flexible(
                child: Text(
                  _status,
                  style: theme.headingStyle(fontSize: 15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'dart:developer' as developer;

import 'package:flutter/material.dart';

import '../../data/stores/void_store.dart';
import '../../services/capture_service.dart';
import '../../services/haptic_service.dart';
import '../../services/share_bridge.dart';
import '../kit/kind.dart';
import '../kit/widgets.dart';
import '../theme/vs_theme.dart';
import '../vault/about_screen.dart';

enum DropPhase { dropping, dropped, duplicate, failed }

/// Shown over the sending app when something is shared to VoidSpace:
/// a small sheet that says what happened, then closes itself.
class ShareDropScreen extends StatefulWidget {
  const ShareDropScreen({super.key, this.preview});

  /// Fixed state for screenshots; skips the share bridge.
  final (DropPhase, String?, Kind?)? preview;

  @override
  State<ShareDropScreen> createState() => _ShareDropScreenState();
}

class _ShareDropScreenState extends State<ShareDropScreen> {
  late DropPhase _phase = widget.preview?.$1 ?? DropPhase.dropping;
  late String? _title = widget.preview?.$2;
  late Kind? _kind = widget.preview?.$3;

  @override
  void initState() {
    super.initState();
    if (widget.preview == null) _run();
  }

  Future<void> _run() async {
    try {
      await VoidStore.init();
      CaptureResult r;
      final file = await ShareBridge.getSharedFile();
      if (file != null) {
        r = await CaptureService.captureFile(file.path, mimeType: file.mimeType, moveSource: true);
      } else {
        final text = await ShareBridge.getSharedText();
        if (text == null || text.trim().isEmpty) {
          await ShareBridge.close();
          return;
        }
        setState(() => _kind = CaptureService.looksLikeLink(text) ? Kind.link : Kind.note);
        r = await CaptureService.captureText(text);
      }
      if (!mounted) return;
      setState(() {
        _phase = r.duplicate ? DropPhase.duplicate : DropPhase.dropped;
        _title = r.item?.title;
        if (r.item != null) _kind = Kind.of(r.item!);
      });
      r.duplicate ? HapticService.light() : HapticService.success();
    } catch (e) {
      developer.log('ShareDrop failed: $e', name: 'ShareDrop');
      if (mounted) setState(() => _phase = DropPhase.failed);
    }
    await Future.delayed(const Duration(milliseconds: 1800));
    ShareBridge.close();
  }

  @override
  Widget build(BuildContext context) {
    final vs = Vs.of(context);
    final (String head, String? sub) = switch (_phase) {
      DropPhase.dropping => ('Dropping into VoidSpace', _kind == Kind.link ? 'Reading the page for a title and gist' : null),
      DropPhase.dropped => ('Dropped', _title),
      DropPhase.duplicate => ('Already in your vault', _title ?? 'Nothing new was added'),
      DropPhase.failed => ('Could not drop this', 'Open VoidSpace and try from the Drop bar'),
    };
    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: 0.32),
      body: GestureDetector(
        onTap: widget.preview == null ? ShareBridge.close : null,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            decoration: BoxDecoration(
              color: vs.sheet,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: vs.rule),
            ),
            child: SafeArea(
              top: false,
              child: Row(children: [
                SizedBox(
                  width: 48,
                  height: 48,
                  child: switch (_phase) {
                    DropPhase.dropping => Stack(alignment: Alignment.center, children: [
                        SizedBox(width: 48, height: 48, child: CircularProgressIndicator(strokeWidth: 2.5, color: vs.signal)),
                        const VsMark(size: 24),
                      ]),
                    DropPhase.dropped => Container(
                        decoration: BoxDecoration(color: vs.signal, shape: BoxShape.circle),
                        child: Icon(Icons.check_rounded, color: vs.onSignal),
                      ),
                    DropPhase.duplicate => _kind != null ? KindGlyph(_kind!, size: 48) : const VsMark(size: 40),
                    DropPhase.failed => Icon(Icons.error_outline_rounded, color: vs.danger, size: 32),
                  },
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(head, style: VsType.day(vs.ink).copyWith(fontSize: 19)),
                    if (sub != null) ...[
                      const SizedBox(height: 4),
                      Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: VsType.small(vs.slate)),
                    ],
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

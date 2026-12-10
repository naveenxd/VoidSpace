import 'dart:developer' as developer;

import 'package:flutter/material.dart';

import '../../data/stores/void_store.dart';
import '../../services/capture_service.dart';
import '../../services/haptic_service.dart';
import '../../services/share_bridge.dart';
import '../kit/kind.dart';
import '../kit/widgets.dart';
import '../theme/vs_theme.dart';

enum DropPhase { dropping, dropped, duplicate, failed }

/// Shown over the sending app when something is shared to VoidSpace:
/// a strip along the bottom that says what happened, then closes itself.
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
    final (String label, Color labelColor, String title) = switch (_phase) {
      DropPhase.dropping => ('Keeping', vs.grey, _kind == Kind.link ? 'Reading the page' : 'Saving'),
      DropPhase.dropped => ('Kept', vs.ink, _title ?? 'Saved'),
      DropPhase.duplicate => ('Already', vs.grey, _title ?? 'Kept before'),
      DropPhase.failed => ('Failed', vs.danger, 'Not kept. Open VoidSpace and paste it in.'),
    };
    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: 0.3),
      body: GestureDetector(
        onTap: widget.preview == null ? ShareBridge.close : null,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            decoration: BoxDecoration(
              color: vs.paper,
              border: Border(top: BorderSide(color: vs.ink, width: 2)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 2,
                    child: _phase == DropPhase.dropping ? LinearProgressIndicator(minHeight: 2, color: vs.ink, backgroundColor: Colors.transparent) : null,
                  ),
                  Hang(
                    label: label,
                    labelColor: labelColor,
                    top: 18,
                    bottom: 22,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: VsType.title(vs.ink)),
                        if (_phase != DropPhase.failed) ...[const SizedBox(height: 2), Text(_kind?.label ?? 'VoidSpace', style: VsType.small(vs.grey))],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

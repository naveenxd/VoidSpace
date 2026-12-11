import 'dart:io';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../../data/models/void_item.dart';
import '../../data/stores/void_store.dart';
import '../../services/ai_service.dart';
import '../../services/haptic_service.dart';
import '../../services/link_metadata_service.dart';
import '../../ui/theme/void_theme.dart';
import '../../ui/widgets/nothing_widgets.dart';
import '../../ui/widgets/tactile_pressable.dart';

enum CaptureMode { note, link, media }

class ManualEntryOverlay extends StatefulWidget {
  final VoidCallback onSave;
  final CaptureMode initialMode;

  const ManualEntryOverlay({
    super.key,
    required this.onSave,
    this.initialMode = CaptureMode.note,
  });

  @override
  State<ManualEntryOverlay> createState() => _ManualEntryOverlayState();
}

class _ManualEntryOverlayState extends State<ManualEntryOverlay> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  late CaptureMode _mode;
  bool _isProcessing = false;
  String? _inlineError;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _controller.addListener(() {
      if (mounted) {
        if (_inlineError != null) _inlineError = null;
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  bool get _looksLikeLink {
    final text = _controller.text.trim();
    if (text.contains('\n') || text.contains(' ')) return false;
    return text.startsWith('http://') ||
        text.startsWith('https://') ||
        (text.contains('.') && text.length > 3);
  }

  Future<void> _pasteFromClipboard() async {
    HapticService.light();
    final data = await Clipboard.getData('text/plain');
    if (data?.text != null && mounted) {
      _controller.text = data!.text!;
      _controller.selection = TextSelection.fromPosition(
        TextPosition(offset: _controller.text.length),
      );
      if (_looksLikeLink) {
        setState(() => _mode = CaptureMode.link);
      }
    }
  }

  Future<void> _saveTextOrLink() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isProcessing) return;

    setState(() {
      _isProcessing = true;
      _inlineError = null;
    });
    HapticService.medium();

    final isLink = _mode == CaptureMode.link || _looksLikeLink;

    try {
      var normalized = text;
      if (isLink && !normalized.startsWith('http')) {
        normalized = 'https://$normalized';
      }

      final checkItem = VoidItem.fallback(
        normalized,
        type: isLink ? 'link' : 'note',
      );
      if (await VoidStore.isDuplicate(checkItem)) {
        throw DuplicateItemException('ALREADY IN VAULT');
      }

      VoidItem item;
      if (isLink) {
        try {
          item = await LinkMetadataService.fetch(normalized)
              .timeout(const Duration(seconds: 20));
        } catch (_) {
          item = VoidItem.fallback(normalized, type: 'link');
        }
      } else {
        try {
          final aiContext = await AIService.analyze(
            text.split('\n').first,
            text,
          ).timeout(const Duration(seconds: 20));

          item = VoidItem(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            type: 'note',
            content: text,
            title: aiContext.title,
            summary: aiContext.summary,
            tldr: aiContext.tldr,
            imageUrl: null,
            createdAt: DateTime.now(),
            tags: aiContext.tags,
            embedding: aiContext.embedding,
          );
        } catch (_) {
          item = VoidItem.fallback(text, type: 'note');
        }
      }

      await VoidStore.add(item);
      HapticService.success();
      widget.onSave();
      if (mounted) Navigator.pop(context);
    } on DuplicateItemException catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _inlineError = e.message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _inlineError = 'SAVE FAILED';
        });
      }
    }
  }

  Future<void> _pickImage() async {
    if (_isProcessing) return;
    setState(() {
      _isProcessing = true;
      _inlineError = null;
    });
    HapticService.light();

    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked == null) {
        if (mounted) setState(() => _isProcessing = false);
        return;
      }

      final fileName = picked.path.split('/').last.split('.').first;
      final item = VoidItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        type: 'image',
        content: picked.path,
        title: fileName.isNotEmpty ? fileName : 'Captured Image',
        summary: 'Saved image (${await File(picked.path).length()} bytes)',
        createdAt: DateTime.now(),
        tags: const ['image'],
      );

      await VoidStore.add(item);
      HapticService.success();
      widget.onSave();
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _inlineError = 'IMAGE IMPORT FAILED';
        });
      }
    }
  }

  Future<void> _pickFile() async {
    if (_isProcessing) return;
    setState(() {
      _isProcessing = true;
      _inlineError = null;
    });
    HapticService.light();

    try {
      final file = await openFile();
      if (file == null) {
        if (mounted) setState(() => _isProcessing = false);
        return;
      }

      final name = file.path.split('/').last;
      final dotIdx = name.lastIndexOf('.');
      final ext = dotIdx != -1 ? name.substring(dotIdx).toLowerCase() : '';
      final type = ext == '.pdf' ? 'pdf' : 'document';
      final item = VoidItem(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        type: type,
        content: file.path,
        title: name,
        summary: 'Local $type file',
        createdAt: DateTime.now(),
        tags: [type],
      );

      await VoidStore.add(item);
      HapticService.success();
      widget.onSave();
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _inlineError = 'FILE IMPORT FAILED';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + bottomInset),
      decoration: BoxDecoration(
        color: theme.bgCard,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        border: Border(top: BorderSide(color: theme.borderMedium)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 2px centered handle bar per components.md Section 14
          Center(
            child: Container(
              width: 36,
              height: 2,
              color: theme.borderMedium,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: NothingDotMatrixText(
                    'CAPTURE',
                    dotSize: 2.2,
                    dotSpacing: 0.8,
                    charSpacing: 3.5,
                    color: theme.textPrimary,
                  ),
                ),
              ),
              if (!_isProcessing && _mode != CaptureMode.media)
                GestureDetector(
                  onTap: _pasteFromClipboard,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: theme.borderMedium),
                    ),
                    child: Text(
                      'PASTE',
                      style: theme.monoStyle(
                        fontSize: 10.5,
                        color: theme.textSecondary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),

          // Segmented Control (1px border-visible, inverted active per components.md Section 8)
          Container(
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: theme.borderMedium),
            ),
            child: Row(
              children: [
                _SegmentTab(
                  label: 'NOTE',
                  selected: _mode == CaptureMode.note,
                  theme: theme,
                  onTap: () => setState(() => _mode = CaptureMode.note),
                ),
                _SegmentTab(
                  label: 'LINK',
                  selected: _mode == CaptureMode.link,
                  theme: theme,
                  onTap: () => setState(() => _mode = CaptureMode.link),
                ),
                _SegmentTab(
                  label: 'FILE',
                  selected: _mode == CaptureMode.media,
                  theme: theme,
                  onTap: () => setState(() => _mode = CaptureMode.media),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          if (_mode == CaptureMode.media) ...[
            Row(
              children: [
                Expanded(
                  child: TactilePressable(
                    onTap: _pickImage,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.borderMedium),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.image_outlined,
                            size: 20,
                            color: theme.textPrimary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'IMAGE',
                            style: theme.monoStyle(
                              fontSize: 11,
                              color: theme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'From gallery',
                            style: theme.bodyStyle(
                              fontSize: 12.5,
                              color: theme.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TactilePressable(
                    onTap: _pickFile,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.borderMedium),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.insert_drive_file_outlined,
                            size: 20,
                            color: theme.textPrimary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'DOCUMENT',
                            style: theme.monoStyle(
                              fontSize: 11,
                              color: theme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'PDF or file',
                            style: theme.bodyStyle(
                              fontSize: 12.5,
                              color: theme.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (_isProcessing) ...[
              const SizedBox(height: 16),
              Text(
                '[IMPORTING...]',
                style: theme.monoStyle(
                  fontSize: 11,
                  color: theme.textTertiary,
                ),
              ),
            ],
          ] else ...[
            Text(
              _mode == CaptureMode.link ? 'URL' : 'CONTENT',
              style: theme.monoStyle(
                fontSize: 11,
                color: theme.textTertiary,
              ),
            ),
            const SizedBox(height: 4),
            TextField(
              controller: _controller,
              focusNode: _focusNode,
              maxLines: _mode == CaptureMode.link ? 2 : 4,
              minLines: 1,
              autofocus: true,
              style: _mode == CaptureMode.link
                  ? theme.monoStyle(fontSize: 13.5, color: theme.textPrimary)
                  : theme.bodyStyle(fontSize: 15, color: theme.textPrimary),
              decoration: InputDecoration(
                hintText: _mode == CaptureMode.link
                    ? 'https://example.com/article'
                    : 'Write a thought, snippet, or note...',
                hintStyle: theme.bodyStyle(
                  fontSize: 14,
                  color: theme.textMuted,
                ),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(
                    color: _inlineError != null
                        ? theme.accent
                        : theme.borderMedium,
                  ),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(
                    color: _inlineError != null
                        ? theme.accent
                        : theme.textPrimary,
                    width: 1.5,
                  ),
                ),
              ),
            ),
            if (_inlineError != null) ...[
              const SizedBox(height: 8),
              Text(
                '[ERROR: $_inlineError]',
                style: theme.monoStyle(fontSize: 11, color: theme.accent),
              ),
            ],
            const SizedBox(height: 20),
            // Primary Pill Button: --text-display bg, --black text, 999px radius
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _controller.text.trim().isEmpty || _isProcessing
                    ? null
                    : _saveTextOrLink,
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.textPrimary,
                  foregroundColor: theme.bgPrimary,
                  disabledBackgroundColor: theme.bgSurface,
                  disabledForegroundColor: theme.textMuted,
                  elevation: 0,
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  _isProcessing
                      ? '[SAVING...]'
                      : (_mode == CaptureMode.link || _looksLikeLink
                          ? 'SAVE LINK'
                          : 'SAVE NOTE'),
                  style: theme.monoStyle(
                    fontSize: 12,
                    color: _controller.text.trim().isEmpty || _isProcessing
                        ? theme.textMuted
                        : theme.bgPrimary,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidTheme theme;
  final VoidCallback onTap;

  const _SegmentTab({
    required this.label,
    required this.selected,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: selected ? theme.textPrimary : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
          ),
          child: Center(
            child: Text(
              label,
              style: theme.monoStyle(
                fontSize: 11,
                color: selected ? theme.bgPrimary : theme.textTertiary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

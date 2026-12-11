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
import '../../ui/widgets/void_snackbar.dart';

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

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _controller.addListener(() {
      if (mounted) setState(() {});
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

    setState(() => _isProcessing = true);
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
        throw DuplicateItemException('This item is already in your vault.');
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
        setState(() => _isProcessing = false);
        VoidSnackBar.show(context, message: e.message, isError: true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isProcessing = false);
        VoidSnackBar.show(
          context,
          message: 'Could not save item: $e',
          isError: true,
        );
      }
    }
  }

  Future<void> _pickImage() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);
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
    } catch (e) {
      if (mounted) {
        setState(() => _isProcessing = false);
        VoidSnackBar.show(
          context,
          message: 'Image import failed: $e',
          isError: true,
        );
      }
    }
  }

  Future<void> _pickFile() async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);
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
    } catch (e) {
      if (mounted) {
        setState(() => _isProcessing = false);
        VoidSnackBar.show(
          context,
          message: 'File import failed: $e',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 22 + bottomInset),
      decoration: BoxDecoration(
        color: theme.bgCard,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(top: BorderSide(color: theme.borderMedium, width: 1.2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: theme.borderMedium,
                borderRadius: BorderRadius.circular(2),
              ),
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
                TactilePressable(
                  onTap: _pasteFromClipboard,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: theme.bgSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: theme.borderSubtle),
                    ),
                    child: Text(
                      'PASTE',
                      style: theme.monoStyle(
                        fontSize: 10.5,
                        color: theme.textPrimary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Nothing OS Mode Pills
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ModeChip(
                label: 'NOTE',
                selected: _mode == CaptureMode.note,
                theme: theme,
                onTap: () => setState(() => _mode = CaptureMode.note),
              ),
              _ModeChip(
                label: 'LINK',
                selected: _mode == CaptureMode.link,
                theme: theme,
                onTap: () => setState(() => _mode = CaptureMode.link),
              ),
              _ModeChip(
                label: 'MEDIA / FILE',
                selected: _mode == CaptureMode.media,
                theme: theme,
                onTap: () => setState(() => _mode = CaptureMode.media),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (_mode == CaptureMode.media) ...[
            Row(
              children: [
                Expanded(
                  child: _MediaOptionCard(
                    icon: Icons.image_outlined,
                    title: 'IMAGE',
                    subtitle: 'From gallery',
                    theme: theme,
                    onTap: _pickImage,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MediaOptionCard(
                    icon: Icons.picture_as_pdf_outlined,
                    title: 'FILE / PDF',
                    subtitle: 'From device',
                    theme: theme,
                    onTap: _pickFile,
                  ),
                ),
              ],
            ),
            if (_isProcessing) ...[
              const SizedBox(height: 18),
              Center(
                child: CircularProgressIndicator(color: theme.accent),
              ),
            ],
          ] else ...[
            TextField(
              controller: _controller,
              focusNode: _focusNode,
              maxLines: _mode == CaptureMode.link ? 2 : 5,
              minLines: _mode == CaptureMode.link ? 1 : 3,
              autofocus: true,
              style: theme.bodyStyle(fontSize: 15, color: theme.textPrimary),
              decoration: InputDecoration(
                hintText: _mode == CaptureMode.link
                    ? 'https://example.com/article'
                    : 'Write a thought, snippet, or note...',
                hintStyle: theme.bodyStyle(
                  fontSize: 14,
                  color: theme.textTertiary,
                ),
                filled: true,
                fillColor: theme.bgSurface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: theme.borderSubtle),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: theme.borderSubtle),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: theme.textPrimary, width: 1.3),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TactilePressable(
              onTap: _controller.text.trim().isEmpty || _isProcessing
                  ? null
                  : _saveTextOrLink,
              pressedScale: 0.97,
              child: Container(
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  color: _controller.text.trim().isEmpty || _isProcessing
                      ? theme.bgSurface
                      : theme.accent,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: _controller.text.trim().isEmpty || _isProcessing
                        ? theme.borderSubtle
                        : theme.accent,
                  ),
                ),
                child: Center(
                  child: _isProcessing
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _mode == CaptureMode.link || _looksLikeLink
                              ? 'SAVE LINK'
                              : 'SAVE NOTE',
                          style: theme.monoStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _controller.text.trim().isEmpty
                                ? theme.textTertiary
                                : Colors.white,
                          ),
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

class _ModeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidTheme theme;
  final VoidCallback onTap;

  const _ModeChip({
    required this.label,
    required this.selected,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TactilePressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? theme.textPrimary : theme.bgSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? theme.textPrimary : theme.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.accent,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: theme.monoStyle(
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? theme.bgPrimary : theme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MediaOptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidTheme theme;
  final VoidCallback onTap;

  const _MediaOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TactilePressable(
      onTap: onTap,
      child: NothingCard(
        showDotGrid: true,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.textPrimary, size: 22),
            const SizedBox(height: 14),
            Text(
              title,
              style: theme.monoStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: theme.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: theme.bodyStyle(fontSize: 12, color: theme.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}

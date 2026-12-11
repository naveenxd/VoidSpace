import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/models/void_item.dart';
import '../../data/stores/void_store.dart';
import '../../services/ai_service.dart';
import '../../services/haptic_service.dart';
import '../../services/link_metadata_service.dart';
import '../theme/void_design.dart';
import '../theme/void_theme.dart';
import '../widgets/void_dialog.dart';
import '../widgets/void_snackbar.dart';

class ItemDetailScreen extends StatefulWidget {
  final VoidItem item;

  const ItemDetailScreen({super.key, required this.item});

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  late VoidItem _item;
  bool _isEditing = false;
  bool _isAnalyzing = false;
  List<VoidItem> _relatedItems = [];

  late TextEditingController _titleCtrl;
  late TextEditingController _summaryCtrl;
  late TextEditingController _contentCtrl;

  @override
  void initState() {
    super.initState();
    _item = widget.item;
    _titleCtrl = TextEditingController(text: _item.title);
    _summaryCtrl = TextEditingController(text: _item.summary ?? '');
    _contentCtrl = TextEditingController(text: _item.content);
    _loadRelated();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _summaryCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadRelated() async {
    try {
      final related = await VoidStore.findSimilar(_item, limit: 3);
      if (mounted) {
        setState(() => _relatedItems = related);
      }
    } catch (_) {}
  }

  Future<void> _saveChanges() async {
    HapticService.medium();
    final updated = _item.copyWith(
      title: _titleCtrl.text.trim().isNotEmpty
          ? _titleCtrl.text.trim()
          : _item.title,
      summary: _summaryCtrl.text.trim(),
      content: _contentCtrl.text.trim(),
    );
    await VoidStore.update(updated);
    if (!mounted) return;
    setState(() {
      _item = updated;
      _isEditing = false;
    });
    VoidSnackBar.show(context, message: 'Saved changes');
  }

  Future<void> _addTagDialog(VoidTheme theme) async {
    final tagCtrl = TextEditingController();
    final newTag = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Add Tag', style: theme.headingStyle(fontSize: 17)),
        content: TextField(
          controller: tagCtrl,
          autofocus: true,
          style: theme.bodyStyle(fontSize: 15, color: theme.textPrimary),
          decoration: InputDecoration(
            hintText: 'e.g. research, design',
            hintStyle: theme.bodyStyle(color: theme.textTertiary),
          ),
          onSubmitted: (val) => Navigator.pop(ctx, val),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: theme.bodyStyle(color: theme.textTertiary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, tagCtrl.text),
            child: Text(
              'Add',
              style: theme.bodyStyle(
                fontWeight: FontWeight.w700,
                color: theme.accent,
              ),
            ),
          ),
        ],
      ),
    );
    tagCtrl.dispose();

    if (newTag != null) {
      final clean = newTag.trim().replaceAll('#', '').toLowerCase();
      if (clean.isNotEmpty && !_item.tags.contains(clean)) {
        final updated = _item.copyWith(tags: [..._item.tags, clean]);
        await VoidStore.update(updated);
        if (mounted) setState(() => _item = updated);
      }
    }
  }

  Future<void> _removeTag(String tag) async {
    HapticService.light();
    final updated = _item.copyWith(
      tags: _item.tags.where((t) => t != tag).toList(),
    );
    await VoidStore.update(updated);
    if (mounted) setState(() => _item = updated);
  }

  Future<void> _distillWithAI() async {
    if (_isAnalyzing) return;
    setState(() => _isAnalyzing = true);
    HapticService.medium();

    try {
      VoidItem updated;
      if (_item.type.toLowerCase() == 'link') {
        final fetched = await LinkMetadataService.fetch(_item.content)
            .timeout(const Duration(seconds: 20));
        updated = _item.copyWith(
          title: fetched.title.isNotEmpty ? fetched.title : _item.title,
          summary: fetched.summary ?? _item.summary,
          tldr: fetched.tldr ?? _item.tldr,
          imageUrl: fetched.imageUrl ?? _item.imageUrl,
          tags: fetched.tags.isNotEmpty ? fetched.tags : _item.tags,
          embedding: fetched.embedding ?? _item.embedding,
        );
      } else {
        final ai = await AIService.analyze(_item.title, _item.content)
            .timeout(const Duration(seconds: 20));
        updated = _item.copyWith(
          title: ai.title.isNotEmpty ? ai.title : _item.title,
          summary: ai.summary.isNotEmpty ? ai.summary : _item.summary,
          tldr: ai.tldr.isNotEmpty ? ai.tldr : _item.tldr,
          tags: ai.tags.isNotEmpty ? ai.tags : _item.tags,
          embedding: ai.embedding ?? _item.embedding,
        );
      }

      await VoidStore.update(updated);
      if (!mounted) return;
      setState(() {
        _item = updated;
        _titleCtrl.text = updated.title;
        _summaryCtrl.text = updated.summary ?? '';
        _isAnalyzing = false;
      });
      VoidSnackBar.show(context, message: 'Distilled with AI');
      _loadRelated();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isAnalyzing = false);
      VoidSnackBar.show(
        context,
        message: 'AI distillation unavailable right now',
        isError: true,
      );
    }
  }

  Future<void> _openExternal() async {
    HapticService.light();
    final lowerType = _item.type.toLowerCase();
    if (lowerType == 'link') {
      final uri = Uri.tryParse(_item.content);
      if (uri != null && await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else if (mounted) {
        VoidSnackBar.show(context, message: 'Cannot open link', isError: true);
      }
    } else if (lowerType == 'image' ||
        lowerType == 'pdf' ||
        lowerType == 'document' ||
        lowerType == 'file') {
      final res = await OpenFilex.open(_item.content);
      if (res.type != ResultType.done && mounted) {
        VoidSnackBar.show(
          context,
          message: 'Could not open file: ${res.message}',
          isError: true,
        );
      }
    }
  }

  Future<void> _confirmTrash() async {
    final confirm = await VoidDialog.show(
      context: context,
      title: 'Move to Trash?',
      message: 'You can restore this item from Trash anytime.',
      confirmText: 'Move to Trash',
    );
    if (confirm == true) {
      await VoidStore.delete(_item.id);
      HapticService.medium();
      if (mounted) Navigator.pop(context);
    }
  }

  void _showShareSheet(VoidTheme theme) {
    HapticService.light();
    showModalBottomSheet(
      context: context,
      backgroundColor: theme.bgCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Share & Export', style: theme.headingStyle(fontSize: 18)),
              const SizedBox(height: 14),
              _ShareOption(
                theme: theme,
                icon: Icons.text_snippet_outlined,
                title: 'Share as Plain Text',
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  await SharePlus.instance.share(
                    ShareParams(
                      text: '${_item.title}\n\n${_item.content}',
                    ),
                  );
                },
              ),
              _ShareOption(
                theme: theme,
                icon: Icons.code_rounded,
                title: 'Export as Markdown',
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  final md = StringBuffer()
                    ..writeln('# ${_item.title}')
                    ..writeln()
                    ..writeln(_item.summary ?? '')
                    ..writeln()
                    ..writeln(_item.content);
                  final dir = await getTemporaryDirectory();
                  final file = File('${dir.path}/void_${_item.id}.md');
                  await file.writeAsString(md.toString());
                  await SharePlus.instance.share(
                    ShareParams(files: [XFile(file.path)]),
                  );
                },
              ),
              _ShareOption(
                theme: theme,
                icon: Icons.picture_as_pdf_outlined,
                title: 'Export as PDF',
                onTap: () async {
                  Navigator.pop(sheetCtx);
                  final doc = pw.Document();
                  doc.addPage(
                    pw.Page(
                      build: (_) => pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            _item.title,
                            style: pw.TextStyle(
                              fontSize: 20,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 12),
                          if (_item.summary != null &&
                              _item.summary!.isNotEmpty)
                            pw.Text(_item.summary!),
                          pw.SizedBox(height: 12),
                          pw.Text(_item.content),
                        ],
                      ),
                    ),
                  );
                  final dir = await getTemporaryDirectory();
                  final file = File('${dir.path}/void_${_item.id}.pdf');
                  await file.writeAsBytes(await doc.save());
                  await SharePlus.instance.share(
                    ShareParams(files: [XFile(file.path)]),
                  );
                },
              ),
              if (_item.type.toLowerCase() != 'note' &&
                  _item.type.toLowerCase() != 'link' &&
                  File(_item.content).existsSync())
                _ShareOption(
                  theme: theme,
                  icon: Icons.attach_file_rounded,
                  title: 'Share Original File',
                  onTap: () async {
                    Navigator.pop(sheetCtx);
                    await SharePlus.instance.share(
                      ShareParams(files: [XFile(_item.content)]),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = VoidTheme.of(context);
    final lowerType = _item.type.toLowerCase();
    final typeColor = VoidDesign.getTypeColor(
      _item.type,
      brightness: theme.brightness,
    );

    return Scaffold(
      backgroundColor: theme.bgPrimary,
      appBar: AppBar(
        backgroundColor: theme.bgPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: theme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_isEditing)
            TextButton(
              onPressed: _saveChanges,
              child: Text(
                'Save',
                style: theme.headingStyle(fontSize: 15, color: theme.accent),
              ),
            )
          else ...[
            IconButton(
              tooltip: 'Edit',
              icon: Icon(Icons.edit_outlined, color: theme.textSecondary),
              onPressed: () => setState(() => _isEditing = true),
            ),
            IconButton(
              tooltip: 'Share',
              icon: Icon(Icons.ios_share_rounded, color: theme.textSecondary),
              onPressed: () => _showShareSheet(theme),
            ),
            IconButton(
              tooltip: 'Move to Trash',
              icon: Icon(Icons.delete_outline_rounded, color: theme.danger),
              onPressed: _confirmTrash,
            ),
          ],
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          // Type Badge + Date
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      VoidDesign.getTypeIcon(_item.type),
                      size: 14,
                      color: typeColor,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      VoidDesign.getTypeLabel(_item.type),
                      style: theme.monoStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: typeColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                _item.createdAt.toLocal().toString().split('.').first,
                style: theme.monoStyle(fontSize: 11, color: theme.textTertiary),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Hero Media for Image / Link
          if (lowerType == 'image' ||
              (lowerType == 'link' &&
                  _item.imageUrl != null &&
                  _item.imageUrl!.isNotEmpty)) ...[
            _buildHeroMedia(theme, lowerType),
            const SizedBox(height: 18),
          ],

          // Title
          if (_isEditing)
            TextField(
              controller: _titleCtrl,
              style: theme.displayStyle(fontSize: 28),
              maxLines: null,
              decoration: InputDecoration(
                labelText: 'Title',
                filled: true,
                fillColor: theme.bgCard,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            )
          else
            Text(
              _item.title.isNotEmpty ? _item.title : 'Untitled Item',
              style: theme.displayStyle(fontSize: 30),
            ),
          const SizedBox(height: 14),

          // Open External Button for Links & Files
          if (lowerType != 'note') ...[
            InkWell(
              onTap: _openExternal,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: theme.bgCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.borderSubtle),
                ),
                child: Row(
                  children: [
                    Icon(
                      lowerType == 'link'
                          ? Icons.open_in_new_rounded
                          : Icons.folder_open_rounded,
                      size: 18,
                      color: theme.accent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _item.content,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.monoStyle(
                          fontSize: 12,
                          color: theme.accent,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.copy_rounded,
                        size: 16,
                        color: theme.textTertiary,
                      ),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: _item.content));
                        VoidSnackBar.show(context, message: 'Copied to clipboard');
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
          ],

          // AI Distillation Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.bgCard,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: theme.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 15,
                      color: theme.saffron,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'AI DISTILLATION',
                      style: theme.monoStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: theme.saffron,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: _isAnalyzing ? null : _distillWithAI,
                      child: _isAnalyzing
                          ? SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: theme.accent,
                              ),
                            )
                          : Text(
                              'Distill',
                              style: theme.bodyStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: theme.accent,
                              ),
                            ),
                    ),
                  ],
                ),
                if (_isEditing)
                  TextField(
                    controller: _summaryCtrl,
                    maxLines: null,
                    style: theme.bodyStyle(
                      fontSize: 14,
                      color: theme.textPrimary,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Add a summary...',
                      border: InputBorder.none,
                    ),
                  )
                else
                  Text(
                    (_item.tldr?.isNotEmpty == true
                            ? _item.tldr
                            : _item.summary) ??
                        'No summary yet. Tap Distill to generate insights.',
                    style: theme.bodyStyle(
                      fontSize: 14,
                      color: theme.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Tags
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ..._item.tags.map(
                (tag) => Chip(
                  label: Text('#$tag'),
                  labelStyle: theme.monoStyle(
                    fontSize: 11.5,
                    color: theme.textPrimary,
                  ),
                  backgroundColor: theme.bgCard,
                  side: BorderSide(color: theme.borderSubtle),
                  deleteIcon: Icon(
                    Icons.close_rounded,
                    size: 15,
                    color: theme.textTertiary,
                  ),
                  onDeleted: () => _removeTag(tag),
                ),
              ),
              ActionChip(
                avatar: Icon(Icons.add_rounded, size: 16, color: theme.accent),
                label: Text(
                  'Add Tag',
                  style: theme.bodyStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: theme.accent,
                  ),
                ),
                backgroundColor: theme.accentSoft,
                side: BorderSide(color: theme.accent.withValues(alpha: 0.4)),
                onPressed: () => _addTagDialog(theme),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Full Note Content
          if (lowerType == 'note') ...[
            Text(
              'CONTENT',
              style: theme.monoStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: theme.textTertiary,
              ),
            ),
            const SizedBox(height: 10),
            if (_isEditing)
              TextField(
                controller: _contentCtrl,
                maxLines: null,
                minLines: 6,
                style: theme.bodyStyle(fontSize: 15, color: theme.textPrimary),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: theme.bgCard,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: theme.bgCard,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: theme.borderSubtle),
                ),
                child: SelectableText(
                  _item.content,
                  style: theme.bodyStyle(
                    fontSize: 15,
                    color: theme.textPrimary,
                    height: 1.65,
                  ),
                ),
              ),
          ],

          // Related in Vault
          if (_relatedItems.isNotEmpty) ...[
            const SizedBox(height: 26),
            Text(
              'RELATED IN VAULT',
              style: theme.monoStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: theme.textTertiary,
              ),
            ),
            const SizedBox(height: 10),
            ..._relatedItems.map(
              (rel) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ItemDetailScreen(item: rel),
                    ),
                  ),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: theme.bgCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: theme.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          VoidDesign.getTypeIcon(rel.type),
                          size: 18,
                          color: VoidDesign.getTypeColor(
                            rel.type,
                            brightness: theme.brightness,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            rel.title.isNotEmpty ? rel.title : rel.content,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.headingStyle(fontSize: 14),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: theme.textTertiary,
                        ),
                      ],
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

  Widget _buildHeroMedia(VoidTheme theme, String lowerType) {
    final pathOrUrl = lowerType == 'image' ? _item.content : (_item.imageUrl ?? '');
    if (pathOrUrl.isEmpty) return const SizedBox.shrink();

    final isRemote = pathOrUrl.startsWith('http');
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: 220,
        width: double.infinity,
        child: isRemote
            ? CachedNetworkImage(
                imageUrl: pathOrUrl,
                fit: BoxFit.cover,
                errorWidget: (_, _, _) => Container(color: theme.bgSurface),
              )
            : (File(pathOrUrl).existsSync()
                ? Image.file(File(pathOrUrl), fit: BoxFit.cover)
                : Container(
                    color: theme.bgSurface,
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: theme.textMuted,
                    ),
                  )),
      ),
    );
  }
}

class _ShareOption extends StatelessWidget {
  final VoidTheme theme;
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _ShareOption({
    required this.theme,
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: theme.bgSurface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 19, color: theme.accent),
      ),
      title: Text(title, style: theme.headingStyle(fontSize: 14.5)),
      onTap: onTap,
    );
  }
}

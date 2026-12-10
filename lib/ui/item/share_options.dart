import 'dart:io';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/models/void_item.dart';
import '../../services/void_share_service.dart';
import '../kit/kind.dart';
import '../kit/widgets.dart';

/// How to send an item out of the vault.
Future<void> showShareOptions(BuildContext context, VoidItem item) {
  return showVsSheet<void>(context, title: 'Share', builder: (ctx) => ShareOptions(item: item, hostContext: context));
}

class ShareOptions extends StatelessWidget {
  const ShareOptions({super.key, required this.item, required this.hostContext});
  final VoidItem item;
  final BuildContext hostContext;

  Future<void> _run(BuildContext sheet, Future<void> Function() job, String failure) async {
    Navigator.pop(sheet);
    try {
      await job();
    } catch (_) {
      if (hostContext.mounted) toast(hostContext, failure, error: true);
    }
  }

  String _asText() {
    final sb = StringBuffer(item.title);
    final gist = gistOf(item);
    if (gist != null) sb.write('\n\n$gist');
    if (item.content.isNotEmpty && item.content != gist) sb.write('\n\n${item.content}');
    if (item.tags.isNotEmpty) sb.write('\n\n${item.tags.map((t) => '#$t').join(' ')}');
    return sb.toString();
  }

  @override
  Widget build(BuildContext context) {
    final local = hasLocalFile(item) && File((item.imageUrl ?? '').replaceFirst('file://', '')).existsSync();
    final kind = Kind.of(item);
    return VsGroup(children: [
      if (local)
        VsRow(
          icon: Icons.insert_drive_file_outlined,
          title: kind == Kind.image ? 'The photo itself' : 'The original file',
          subtitle: 'Exactly as you dropped it',
          onTap: () => _run(context, () async {
            await SharePlus.instance.share(ShareParams(files: [XFile(item.imageUrl!.replaceFirst('file://', ''))]));
          }, 'The original file is missing.'),
        ),
      VsRow(
        icon: Icons.notes_rounded,
        title: 'As text',
        subtitle: 'Title, gist, content and shelves',
        onTap: () => _run(context, () => SharePlus.instance.share(ShareParams(text: _asText(), subject: item.title)), 'Could not share.'),
      ),
      VsRow(
        icon: Icons.tag_rounded,
        title: 'Markdown file',
        subtitle: 'For notes apps and editors',
        onTap: () => _run(context, () async {
          final f = await VoidShareService.generateMarkdownFile(item);
          await SharePlus.instance.share(ShareParams(files: [XFile(f.path)]));
        }, 'Could not create the Markdown file.'),
      ),
      VsRow(
        icon: Icons.picture_as_pdf_outlined,
        title: 'PDF',
        subtitle: 'A printable page, made on this phone',
        onTap: () => _run(context, () async {
          final f = await VoidShareService.generatePdfFile(item);
          await SharePlus.instance.share(ShareParams(files: [XFile(f.path)]));
        }, 'Could not create the PDF.'),
      ),
      if (kind == Kind.note || kind == Kind.link)
        VsRow(
          icon: Icons.public_rounded,
          title: 'Web page',
          subtitle: 'Uploads a copy to x.devh.in and shares its link',
          onTap: () => _run(context, () async {
            final url = await VoidShareService.shareAsWebsite(item);
            await SharePlus.instance.share(ShareParams(text: url, subject: item.title));
          }, 'Could not publish the page. Check your connection.'),
        ),
    ]);
  }
}

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/models/void_item.dart';
import '../../services/void_share_service.dart';
import '../kit/kind.dart';
import '../kit/widgets.dart';

/// How to send an item out of the vault.
Future<void> showShareOptions(BuildContext context, VoidItem item) {
  return showVsSheet<void>(
    context,
    title: 'Share',
    builder: (ctx) => ShareOptions(item: item, hostContext: context),
  );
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (local)
          SheetChoice(
            title: kind == Kind.image ? 'The photo' : 'The file',
            note: 'Exactly as kept',
            onTap: () => _run(context, () async {
              await SharePlus.instance.share(ShareParams(files: [XFile(item.imageUrl!.replaceFirst('file://', ''))]));
            }, 'The original file is missing.'),
          ),
        SheetChoice(
          title: 'Text',
          note: 'Title, gist, content, shelves',
          onTap: () => _run(context, () => SharePlus.instance.share(ShareParams(text: _asText(), subject: item.title)), 'Not shared.'),
        ),
        SheetChoice(
          title: 'Markdown',
          note: 'A .md file for notes apps',
          onTap: () => _run(context, () async {
            final f = await VoidShareService.generateMarkdownFile(item);
            await SharePlus.instance.share(ShareParams(files: [XFile(f.path)]));
          }, 'Markdown file not made.'),
        ),
        SheetChoice(
          title: 'PDF',
          note: 'A printable page, made on this phone',
          onTap: () => _run(context, () async {
            final f = await VoidShareService.generatePdfFile(item);
            await SharePlus.instance.share(ShareParams(files: [XFile(f.path)]));
          }, 'PDF not made.'),
        ),
        if (kind == Kind.note || kind == Kind.link)
          SheetChoice(
            title: 'Web page',
            note: 'Uploads a copy to x.devh.in and shares the link',
            onTap: () => _run(context, () async {
              final url = await VoidShareService.shareAsWebsite(item);
              await SharePlus.instance.share(ShareParams(text: url, subject: item.title));
            }, 'Not published. Check the connection.'),
          ),
      ],
    );
  }
}

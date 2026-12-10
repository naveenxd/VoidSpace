import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../app/feature_flags.dart';
import '../data/models/void_item.dart';
import '../data/stores/void_store.dart';
import 'ai_service.dart';
import 'cloudflare_ai_service.dart';
import 'link_metadata_service.dart';

/// What a drop turned into.
class CaptureResult {
  const CaptureResult._(this.item, this.duplicate);
  const CaptureResult.saved(VoidItem item) : this._(item, false);
  const CaptureResult.duplicate() : this._(null, true);

  final VoidItem? item;
  final bool duplicate;
}

/// One path for everything that enters the vault: the in-app Drop sheet,
/// the Quick note shortcut and the Android share sheet all call this.
class CaptureService {
  CaptureService._();

  static final _urlPattern = RegExp(
    r'^(https?:\/\/)?(([a-zA-Z0-9-]+\.)+[a-zA-Z]{2,})(:\d+)?(\/\S*)?$',
    caseSensitive: false,
  );

  /// True when [text] is a single web address (with or without scheme).
  static bool looksLikeLink(String text) {
    final t = text.trim();
    return t.isNotEmpty && !t.contains('\n') && _urlPattern.hasMatch(t);
  }

  /// `https://` prefixed form of a link the user typed without a scheme.
  static String normaliseLink(String text) {
    final t = text.trim();
    return t.startsWith(RegExp(r'https?://', caseSensitive: false)) ? t : 'https://$t';
  }

  /// Host of a link-like [text], or null.
  static String? hostOf(String text) {
    if (!looksLikeLink(text)) return null;
    final host = Uri.tryParse(normaliseLink(text))?.host ?? '';
    return host.isEmpty ? null : host.replaceFirst(RegExp(r'^www\.'), '');
  }

  /// Save a link or a note. Network enrichment is best-effort and time-boxed.
  static Future<CaptureResult> captureText(String raw) async {
    final text = raw.trim();
    if (text.isEmpty) throw ArgumentError('Nothing to save');
    final isLink = looksLikeLink(text);
    final value = isLink ? normaliseLink(text) : text;

    if (await VoidStore.isDuplicate(VoidItem.fallback(value, type: isLink ? 'link' : 'note'))) {
      return const CaptureResult.duplicate();
    }

    VoidItem item;
    if (isLink) {
      try {
        item = await LinkMetadataService.fetch(value).timeout(const Duration(seconds: 20));
      } catch (_) {
        item = VoidItem.fallback(value, type: 'link');
      }
    } else {
      try {
        final ai = await AIService.analyze(text.split('\n').first, text).timeout(const Duration(seconds: 20));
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

    try {
      await VoidStore.add(item);
    } on DuplicateItemException {
      return const CaptureResult.duplicate();
    }
    return CaptureResult.saved(item);
  }

  /// Kind for a MIME type or file name.
  @visibleForTesting
  static String kindFor({String? mimeType, required String fileName}) {
    final m = mimeType ?? '';
    final ext = fileName.contains('.') ? fileName.split('.').last.toLowerCase() : '';
    if (m.startsWith('image/') || const {'jpg', 'jpeg', 'png', 'webp', 'gif', 'heic'}.contains(ext)) return 'image';
    if (m.startsWith('video/') || const {'mp4', 'mov', 'webm', 'mkv'}.contains(ext)) return 'video';
    if (m == 'application/pdf' || ext == 'pdf') return 'pdf';
    if (m.startsWith('text/') || const {'txt', 'md', 'doc', 'docx', 'odt', 'rtf'}.contains(ext)) return 'document';
    return 'file';
  }

  /// Copy a file into the vault and save it. Images get an AI description when
  /// cloud summaries are on. [moveSource] deletes the original (share cache).
  static Future<CaptureResult> captureFile(String path, {String? mimeType, String? displayName, bool moveSource = false}) async {
    final source = File(path);
    if (!await source.exists()) throw FileSystemException('File not found', path);

    // The name comes from another app or the picker: keep it a plain file name.
    final raw = displayName ?? path.split(Platform.pathSeparator).last;
    final name = raw.replaceAll(RegExp(r'[\\/\x00]'), '_').replaceAll(RegExp(r'^\.+'), '').trim();
    final kind = kindFor(mimeType: mimeType, fileName: name);
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final dir = await getApplicationDocumentsDirectory();
    final kept = await source.copy('${dir.path}/$stamp-${name.isEmpty ? 'file' : name}');
    if (moveSource) {
      try {
        await source.delete();
      } catch (_) {}
    }

    final size = '${(await kept.length() / 1024 / 1024).toStringAsFixed(2)}MB';
    var item = VoidItem(
      id: stamp.toString(),
      type: kind,
      content: '${kind.toUpperCase()} • $size',
      title: name,
      summary: '${kind.toUpperCase()} • $size',
      imageUrl: kept.path,
      createdAt: DateTime.now(),
      tags: [kind],
    );
    await VoidStore.add(item);

    if (isAiEnabled && kind == 'image') {
      try {
        final ai = await CloudflareAIService.analyzeImage(kept.path).timeout(const Duration(seconds: 45));
        if (ai != null) {
          item = item.copyWith(
            content: ai.summary,
            title: ai.title.isNotEmpty ? ai.title : name,
            summary: ai.summary,
            tldr: ai.tldr,
            tags: ai.tags,
          );
          await VoidStore.update(item);
        }
      } catch (_) {}
    }
    return CaptureResult.saved(item);
  }
}

import 'package:flutter/foundation.dart';

import '../../app/feature_flags.dart';
import '../../data/models/void_item.dart';
import '../../data/stores/void_store.dart';
import '../../services/model_manager.dart';

/// A search result and the plain reason it came back.
class RecallHit {
  const RecallHit(this.item, this.reason, {this.byMeaning = false});
  final VoidItem item;
  final String reason;
  final bool byMeaning;
}

/// Keyword search over the given items, merged with on-device semantic search
/// when the model is loaded. Meaning matches come first.
class RecallEngine {
  RecallEngine._();

  static bool get meaningAvailable => isAiEnabled && ModelManager.instance.isReady;

  /// Which field of [item] contains [q] (lowercase), as a short phrase.
  @visibleForTesting
  static String? textMatchReason(VoidItem item, String q) {
    if (q.isEmpty) return null;
    if (item.title.toLowerCase().contains(q)) return 'in the title';
    for (final tag in item.tags) {
      if (tag.toLowerCase().contains(q)) return 'on shelf $tag';
    }
    if ((item.tldr?.toLowerCase().contains(q) ?? false) || (item.summary?.toLowerCase().contains(q) ?? false)) {
      return 'in the gist';
    }
    if (item.content.toLowerCase().contains(q)) return 'in the text';
    return null;
  }

  static Future<List<RecallHit>> run(List<VoidItem> items, String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final hits = <RecallHit>[];
    final seen = <String>{};

    if (meaningAvailable && q.length >= 3) {
      try {
        final allowed = {for (final i in items) i.id};
        for (final i in await VoidStore.semanticSearch(q)) {
          if (!allowed.contains(i.id) || !seen.add(i.id)) continue;
          final text = textMatchReason(i, q);
          hits.add(RecallHit(i, text ?? 'same idea', byMeaning: text == null));
        }
      } catch (_) {}
    }
    for (final i in items) {
      if (seen.contains(i.id)) continue;
      final r = textMatchReason(i, q);
      if (r != null && seen.add(i.id)) hits.add(RecallHit(i, r));
    }
    return hits;
  }
}

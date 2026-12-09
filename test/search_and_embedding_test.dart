import 'package:flutter_test/flutter_test.dart';
import 'package:void_space/data/models/void_item.dart';
import 'package:void_space/services/embedding_service.dart';
import 'package:void_space/services/rag_service.dart';
import 'package:void_space/ui/home/controllers/home_controller.dart';

VoidItem item(String id, {String title = '', String content = '', List<String> tags = const [], String? summary}) =>
    VoidItem(id: id, type: 'note', content: content, title: title, summary: summary, createdAt: DateTime(2026), tags: tags);

void main() {
  test('l2Normalize yields a unit vector', () {
    final v = EmbeddingService.l2NormalizePublic([3, 4]);
    expect(v[0], closeTo(0.6, 1e-9));
    expect(v[1], closeTo(0.8, 1e-9));
  });

  test('cosine similarity of identical normalized vectors is 1', () {
    final v = EmbeddingService.l2NormalizePublic([1, 2, 3]);
    expect(EmbeddingService.cosineSimilarity(v, v), closeTo(1, 1e-9));
    expect(EmbeddingService.cosineSimilarity(v, [1.0]), 0.0);
  });

  test('meanPool ignores padded tokens', () {
    final pooled = EmbeddingService.meanPool([[2.0, 4.0], [4.0, 8.0], [100.0, 100.0]], [1, 1, 0]);
    expect(pooled, [3.0, 6.0]);
  });

  test('embed returns null (keyword fallback) when model is not installed', () async {
    expect(await EmbeddingService.embed('hello'), isNull);
  });

  test('keyword search ranks title matches first', () async {
    final items = [
      item('a', title: 'Gardening tips', content: 'soil'),
      item('b', title: 'Notes', content: 'gardening is fun'),
    ];
    final ids = await RagService.search('gardening', items);
    expect(ids.first, 'a');
  });

  test('match reason names the field that matched', () {
    final i = item('x', title: 'Flutter', tags: ['dart'], summary: 'about widgets', content: 'body text');
    expect(HomeController.textMatchReason(i, 'flut'), 'matched in title');
    expect(HomeController.textMatchReason(i, 'dart'), 'matched tag #dart');
    expect(HomeController.textMatchReason(i, 'widgets'), 'matched in summary');
    expect(HomeController.textMatchReason(i, 'body'), 'matched in content');
    expect(HomeController.textMatchReason(i, 'zzz'), isNull);
  });
}

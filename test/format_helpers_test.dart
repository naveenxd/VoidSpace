import 'package:flutter_test/flutter_test.dart';
import 'package:void_space/ui/utils/type_helpers.dart';

void main() {
  final now = DateTime(2026, 12, 10, 12);
  test('compact dates', () {
    expect(formatCompactDate(now.subtract(const Duration(seconds: 5)), now: now), 'now');
    expect(formatCompactDate(now.subtract(const Duration(minutes: 7)), now: now), '7m');
    expect(formatCompactDate(now.subtract(const Duration(hours: 3)), now: now), '3h');
    expect(formatCompactDate(now.subtract(const Duration(days: 2)), now: now), '2d');
    expect(formatCompactDate(now.subtract(const Duration(days: 15)), now: now), '2w');
    expect(formatCompactDate(DateTime(2026, 3, 4), now: now), '4 Mar');
    expect(formatCompactDate(DateTime(2025, 3, 4), now: now), '4 Mar 2025');
  });

  test('card snippet prefers AI text, falls back to note body', () {
    expect(cardSnippet('link', 'T', 'https://x', 'one liner', 'long'), 'one liner');
    expect(cardSnippet('link', 'T', 'https://x', '', '  summary\n text '), 'summary text');
    expect(cardSnippet('note', 'Title', 'Some body\ntext', null, null), 'Some body text');
    expect(cardSnippet('note', 'Same', 'Same', null, null), isNull);
    expect(cardSnippet('link', 'T', 'https://x', null, null), isNull);
  });
}

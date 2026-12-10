import 'package:flutter_test/flutter_test.dart';
import 'package:void_space/ui/utils/safe_url.dart';

void main() {
  test('only http(s) links with a host are allowed', () {
    expect(safeWebUri('https://example.com/a?b=1'), isNotNull);
    expect(safeWebUri(' http://example.com '), isNotNull);
    expect(safeWebUri('intent://scan/#Intent;scheme=zxing;end'), isNull);
    expect(safeWebUri('file:///data/data/x/databases/void.db'), isNull);
    expect(safeWebUri('content://media/1'), isNull);
    expect(safeWebUri('javascript:alert(1)'), isNull);
    expect(safeWebUri('https://'), isNull);
    expect(safeWebUri('not a url'), isNull);
  });
}

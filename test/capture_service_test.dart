import 'package:flutter_test/flutter_test.dart';
import 'package:void_space/services/capture_service.dart';
import 'package:void_space/ui/kit/kind.dart';

void main() {
  test('links are recognised with or without a scheme', () {
    expect(CaptureService.looksLikeLink('https://sqlite.org/wal.html'), isTrue);
    expect(CaptureService.looksLikeLink('sqlite.org/wal.html'), isTrue);
    expect(CaptureService.looksLikeLink('buy oat milk'), isFalse);
    expect(CaptureService.looksLikeLink('see sqlite.org\nlater'), isFalse);
    expect(CaptureService.normaliseLink('sqlite.org'), 'https://sqlite.org');
    expect(CaptureService.hostOf('https://www.example.com/a'), 'example.com');
  });

  test('file kinds come from MIME type or extension', () {
    expect(CaptureService.kindFor(mimeType: 'image/png', fileName: 'x'), 'image');
    expect(CaptureService.kindFor(fileName: 'Lease.PDF'), 'pdf');
    expect(CaptureService.kindFor(fileName: 'notes.md'), 'document');
    expect(CaptureService.kindFor(fileName: 'archive.zip'), 'file');
  });

  test('stored types fold into four kinds', () {
    expect(Kind.ofType('pdf'), Kind.file);
    expect(Kind.ofType('social'), Kind.link);
    expect(Kind.ofType('text'), Kind.note);
    expect(dayLabel(DateTime(2026, 12, 9, 23), now: DateTime(2026, 12, 10, 1)), 'Yesterday');
    expect(dayLabel(DateTime(2026, 12, 1), now: DateTime(2026, 12, 10)), '1 Dec');
    expect(dayLabel(DateTime(2026, 12, 8), now: DateTime(2026, 12, 10)), 'Tue');
    expect(dayLabel(DateTime(2025, 12, 1), now: DateTime(2026, 12, 10)), '1 Dec ’25');
  });
}

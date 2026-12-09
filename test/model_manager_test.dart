import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:void_space/services/model_manager.dart';

void main() {
  late Directory tmp;
  final payload = utf8.encode('fake-model-bytes' * 100);
  final goodHash = sha256.convert(payload).toString();

  setUp(() => tmp = Directory.systemTemp.createTempSync('mm_test'));
  tearDown(() => tmp.deleteSync(recursive: true));

  ModelManager make(String hash, http.Client Function() client) => ModelManager.test(
        url: 'https://example.invalid/model.onnx',
        expectedSha256: hash,
        clientFactory: client,
        dirProvider: () async => tmp,
      );

  test('downloads, verifies hash and installs', () async {
    final mm = make(goodHash, () => MockClient.streaming((req, _) async =>
        http.StreamedResponse(Stream.value(payload), 200, contentLength: payload.length)));
    var installed = false;
    mm.onInstalled = () => installed = true;
    await mm.download();
    expect(mm.state, ModelState.ready);
    expect(installed, isTrue);
    expect(await (await mm.modelFile()).length(), payload.length);
  });

  test('rejects and discards a file with the wrong hash', () async {
    final mm = make('0' * 64, () => MockClient.streaming((req, _) async =>
        http.StreamedResponse(Stream.value(payload), 200, contentLength: payload.length)));
    await mm.download();
    expect(mm.state, ModelState.error);
    expect(await (await mm.modelFile()).exists(), isFalse);
    expect(await File('${(await mm.modelFile()).path}.part').exists(), isFalse);
  });

  test('refuses to download when no hash is pinned', () async {
    final mm = make('', () => MockClient.streaming((req, _) async =>
        http.StreamedResponse(Stream.value(payload), 200)));
    await mm.download();
    expect(mm.state, ModelState.error);
    expect(mm.error, contains('not pinned'));
  });

  test('HTTP error surfaces as error state; delete resets', () async {
    final mm = make(goodHash, () => MockClient.streaming(
        (req, _) async => http.StreamedResponse(const Stream.empty(), 404)));
    await mm.download();
    expect(mm.state, ModelState.error);
    await mm.delete();
    expect(mm.state, ModelState.notInstalled);
  });
}

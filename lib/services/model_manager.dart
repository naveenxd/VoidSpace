import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Where the on-device embedding model comes from.
///
/// int8-quantized all-MiniLM-L6-v2 (same tokenizer/inputs/outputs as the old
/// bundled fp32 model, ~23 MB instead of 87 MB).
class ModelSource {
  static const String url =
      'https://huggingface.co/Xenova/all-MiniLM-L6-v2/resolve/main/onnx/model_quantized.onnx';

  /// SHA-256 of the file at [url]. Downloads are refused until this is pinned:
  /// run `scripts/pin_model_hash.sh` once (see README).
  static const String sha256Hex = 'afdb6f1a0e45b715d0bb9b11772f032c399babd23bfc31fed1c170afc848bdb1';

  static const String fileName = 'model_quantized.onnx';
}

enum ModelState { notInstalled, downloading, ready, error }

/// Downloads, verifies, stores and deletes the embedding model.
/// UI listens to this ChangeNotifier.
class ModelManager extends ChangeNotifier {
  ModelManager._({
    String? url,
    String? expectedSha256,
    http.Client Function()? clientFactory,
    Future<Directory> Function()? dirProvider,
  })  : _url = url ?? ModelSource.url,
        _expectedSha = (expectedSha256 ?? ModelSource.sha256Hex).toLowerCase(),
        _clientFactory = clientFactory ?? http.Client.new,
        _dirProvider = dirProvider ?? getApplicationSupportDirectory;

  static final ModelManager instance = ModelManager._();

  /// For tests.
  @visibleForTesting
  factory ModelManager.test({
    required String url,
    required String expectedSha256,
    required http.Client Function() clientFactory,
    required Future<Directory> Function() dirProvider,
  }) =>
      ModelManager._(
        url: url,
        expectedSha256: expectedSha256,
        clientFactory: clientFactory,
        dirProvider: dirProvider,
      );

  final String _url;
  final String _expectedSha;
  final http.Client Function() _clientFactory;
  final Future<Directory> Function() _dirProvider;

  ModelState _state = ModelState.notInstalled;
  double _progress = 0;
  String? _error;
  http.Client? _client;
  bool _cancelled = false;
  bool _checked = false;

  ModelState get state => _state;
  double get progress => _progress;
  String? get error => _error;
  bool get isReady => _state == ModelState.ready;
  bool get isDownloading => _state == ModelState.downloading;

  /// Called after a download succeeds / the model is deleted.
  void Function()? onInstalled;
  void Function()? onRemoved;

  Future<File> modelFile() async {
    final base = await _dirProvider();
    final dir = Directory('${base.path}/models');
    if (!await dir.exists()) await dir.create(recursive: true);
    return File('${dir.path}/${ModelSource.fileName}');
  }

  /// Look at disk once and set the initial state.
  Future<void> refresh() async {
    if (_state == ModelState.downloading) return;
    final f = await modelFile();
    _state = await f.exists() && await f.length() > 0
        ? ModelState.ready
        : ModelState.notInstalled;
    _checked = true;
    notifyListeners();
  }

  Future<bool> isInstalled() async {
    if (!_checked) await refresh();
    return _state == ModelState.ready;
  }

  Future<void> download() async {
    if (_state == ModelState.downloading) return;
    _cancelled = false;
    _error = null;
    _progress = 0;
    _state = ModelState.downloading;
    notifyListeners();

    final target = await modelFile();
    final part = File('${target.path}.part');
    final client = _clientFactory();
    _client = client;
    IOSink? sink;
    try {
      if (_expectedSha.isEmpty) {
        throw StateError(
            'Model hash is not pinned in this build (see README: scripts/pin_model_hash.sh).');
      }
      final response = await client.send(http.Request('GET', Uri.parse(_url)));
      if (response.statusCode != 200) {
        throw HttpException('Server returned ${response.statusCode}');
      }
      final total = response.contentLength ?? 0;
      var received = 0;
      final output = AccumulatorSink<Digest>();
      final hasher = sha256.startChunkedConversion(output);
      sink = part.openWrite();
      await for (final chunk in response.stream) {
        if (_cancelled) throw const _Cancelled();
        sink.add(chunk);
        hasher.add(chunk);
        received += chunk.length;
        if (total > 0) {
          _progress = received / total;
          notifyListeners();
        }
      }
      hasher.close();
      await sink.flush();
      await sink.close();
      sink = null;

      final actual = output.events.single.toString();
      if (actual != _expectedSha) {
        throw StateError('Checksum mismatch; download discarded.');
      }
      if (await target.exists()) await target.delete();
      await part.rename(target.path);
      _state = ModelState.ready;
      _progress = 1;
      notifyListeners();
      onInstalled?.call();
    } on _Cancelled {
      await _cleanup(sink, part);
      _state = ModelState.notInstalled;
      _progress = 0;
      notifyListeners();
    } catch (e) {
      await _cleanup(sink, part);
      _error = e.toString().replaceFirst('Bad state: ', '');
      _state = ModelState.error;
      notifyListeners();
    } finally {
      client.close();
      _client = null;
    }
  }

  void cancel() {
    _cancelled = true;
    _client?.close();
  }

  Future<void> delete() async {
    cancel();
    final f = await modelFile();
    if (await f.exists()) await f.delete();
    final part = File('${f.path}.part');
    if (await part.exists()) await part.delete();
    _state = ModelState.notInstalled;
    _progress = 0;
    _error = null;
    notifyListeners();
    onRemoved?.call();
  }

  Future<void> _cleanup(IOSink? sink, File part) async {
    try {
      await sink?.close();
    } catch (_) {}
    try {
      if (await part.exists()) await part.delete();
    } catch (_) {}
  }
}

class _Cancelled implements Exception {
  const _Cancelled();
}

/// Minimal sink collecting a chunked-conversion result.
class AccumulatorSink<T> implements Sink<T> {
  final List<T> events = [];
  @override
  void add(T data) => events.add(data);
  @override
  void close() {}
}

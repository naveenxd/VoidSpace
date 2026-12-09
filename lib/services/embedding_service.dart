import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:onnxruntime/onnxruntime.dart';

import 'model_manager.dart';
import 'tokenizer.dart';

/// Local embedding service using the int8-quantized all-MiniLM-L6-v2 ONNX
/// model, downloaded on demand (see [ModelManager]).
///
/// The model is loaded lazily on the first embed, inside a long-lived
/// background isolate that owns the ONNX session (no FFI pointers cross
/// isolate boundaries). Until the model is installed, [embed] returns null and
/// callers fall back to keyword search.
class EmbeddingService {
  static Isolate? _isolate;
  static SendPort? _worker;
  static Future<bool>? _starting;
  static bool _failed = false;

  /// True once the worker has loaded the model.
  static bool get isInitialized => _worker != null;

  /// Make sure the model is loaded if (and only if) it is installed.
  static Future<bool> ensureReady() {
    if (_worker != null) return Future.value(true);
    if (_failed) return Future.value(false);
    return _starting ??= _start().whenComplete(() => _starting = null);
  }

  /// Retry after a failure / after a fresh download.
  static void reset() {
    dispose();
    _failed = false;
  }

  static Future<bool> _start() async {
    try {
      if (!await ModelManager.instance.isInstalled()) return false;
      final file = await ModelManager.instance.modelFile();
      final tokenizerJson =
          await rootBundle.loadString('assets/models/tokenizer.json');

      final ready = ReceivePort();
      _isolate = await Isolate.spawn(
        _worker_main,
        _WorkerInit(ready.sendPort, file.path, tokenizerJson),
      );
      final first = await ready.first.timeout(const Duration(seconds: 60));
      if (first is SendPort) {
        _worker = first;
        debugPrint('EmbeddingService: model loaded');
        return true;
      }
      throw StateError('$first');
    } catch (e) {
      debugPrint('EmbeddingService: init failed: $e');
      _failed = true;
      dispose();
      return false;
    }
  }

  /// Generate a 384-dimensional embedding for the given text, or null if the
  /// model is not installed/ready or embedding fails.
  static Future<List<double>?> embed(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    if (!await ensureReady()) return null;
    final reply = ReceivePort();
    try {
      _worker!.send(['embed', trimmed, reply.sendPort]);
      final result = await reply.first.timeout(const Duration(seconds: 30));
      if (result is List) return result.cast<double>();
      return null;
    } catch (e) {
      debugPrint('EmbeddingService: embed failed: $e');
      return null;
    } finally {
      reply.close();
    }
  }

  /// Stop the worker and free the model.
  static void dispose() {
    try {
      _worker?.send(['stop']);
    } catch (_) {}
    _isolate?.kill(priority: Isolate.beforeNextEvent);
    _isolate = null;
    _worker = null;
  }

  // ---- worker side ------------------------------------------------------

  /// Run inference synchronously with an already-created session.
  /// Public for the worker; not meant for UI-thread use.
  static List<double>? embedSync(
      OrtSession session, WordPieceTokenizer tokenizer, String text) {
    final trimmedText = text.trim();
    if (trimmedText.isEmpty) return null;
    final safeText =
        trimmedText.length > 10000 ? trimmedText.substring(0, 10000) : trimmedText;

    OrtValueTensor? inputIdsTensor;
    OrtValueTensor? attentionMaskTensor;
    OrtValueTensor? tokenTypeIdsTensor;
    OrtRunOptions? runOptions;
    List<OrtValue?>? outputs;

    try {
      // Tokenize
      final encoded = tokenizer.encode(safeText);

      final inputIds = encoded['input_ids'];
      final attentionMask = encoded['attention_mask'];
      final tokenTypeIds = encoded['token_type_ids'];

      // Validate tokenizer output
      if (inputIds == null || attentionMask == null || tokenTypeIds == null) {
        debugPrint('EmbeddingService: Tokenizer returned null lists');
        return null;
      }

      if (inputIds.length != WordPieceTokenizer.maxLength ||
          attentionMask.length != WordPieceTokenizer.maxLength ||
          tokenTypeIds.length != WordPieceTokenizer.maxLength) {
        debugPrint('EmbeddingService: Tokenizer output length mismatch: '
            'ids=${inputIds.length}, mask=${attentionMask.length}, types=${tokenTypeIds.length}');
        return null;
      }

      // Validate no negative values in input_ids
      for (int i = 0; i < inputIds.length; i++) {
        if (inputIds[i] < 0) {
          debugPrint('EmbeddingService: Negative input_id at index $i: ${inputIds[i]}');
          return null;
        }
      }

      // Create ONNX tensors — shape [1, 128]
      final shape = [1, WordPieceTokenizer.maxLength];

      final int64InputIds = Int64List.fromList(
        inputIds.map((e) => e.toInt()).toList(),
      );
      final int64AttentionMask = Int64List.fromList(
        attentionMask.map((e) => e.toInt()).toList(),
      );
      final int64TokenTypeIds = Int64List.fromList(
        tokenTypeIds.map((e) => e.toInt()).toList(),
      );

      inputIdsTensor = OrtValueTensor.createTensorWithDataList(
        int64InputIds, shape,
      );
      attentionMaskTensor = OrtValueTensor.createTensorWithDataList(
        int64AttentionMask, shape,
      );
      tokenTypeIdsTensor = OrtValueTensor.createTensorWithDataList(
        int64TokenTypeIds, shape,
      );

      // Build input map using actual model input names
      final modelInputNames = session.inputNames;
      final inputs = <String, OrtValue>{};

      for (final name in modelInputNames) {
        if (name == 'input_ids') {
          inputs[name] = inputIdsTensor;
        } else if (name == 'attention_mask') {
          inputs[name] = attentionMaskTensor;
        } else if (name == 'token_type_ids') {
          inputs[name] = tokenTypeIdsTensor;
        }
      }

      if (inputs.length != modelInputNames.length) {
        debugPrint('EmbeddingService: Input name mismatch. '
            'Model expects: $modelInputNames, we have: ${inputs.keys.toList()}');
        return null;
      }

      // Run inference SYNCHRONOUSLY (runAsync uses isolates which can crash
      // on some devices due to FFI pointer issues across isolate boundaries)
      runOptions = OrtRunOptions();
      outputs = session.run(runOptions, inputs);

      if (outputs.isEmpty) {
        debugPrint('EmbeddingService: No output from model');
        return null;
      }

      // Parse output
      final output = outputs.first;
      if (output == null) {
        debugPrint('EmbeddingService: First output is null');
        return null;
      }

      final data = output.value;
      List<double> embedding;

      if (data is List<List<List<double>>>) {
        // Shape [1, 128, 384]
        if (data.isEmpty || data[0].isEmpty) {
          debugPrint('EmbeddingService: Empty output tensor');
          return null;
        }
        embedding = meanPool(data[0], attentionMask);
      } else if (data is List) {
        // Flatten and try to parse
        final flat = flatten(data);
        const hiddenSize = 384;
        final seqLen = WordPieceTokenizer.maxLength;

        if (flat.isEmpty) {
          debugPrint('EmbeddingService: Flattened output is empty');
          return null;
        } else if (flat.length == seqLen * hiddenSize) {
          // Reshape [128, 384]
          final tokenEmbeddings = <List<double>>[];
          for (int i = 0; i < seqLen; i++) {
            tokenEmbeddings.add(flat.sublist(i * hiddenSize, (i + 1) * hiddenSize));
          }
          embedding = meanPool(tokenEmbeddings, attentionMask);
        } else if (flat.length == hiddenSize) {
          // Already pooled
          embedding = flat;
        } else {
          debugPrint('EmbeddingService: Unexpected output size: ${flat.length} '
              '(expected ${seqLen * hiddenSize} or $hiddenSize)');
          return null;
        }
      } else {
        debugPrint('EmbeddingService: Unexpected output type: ${data.runtimeType}');
        return null;
      }

      // Validate embedding has no NaN/Inf values
      for (int i = 0; i < embedding.length; i++) {
        if (embedding[i].isNaN || embedding[i].isInfinite) {
          debugPrint('EmbeddingService: NaN/Inf in embedding at index $i');
          return null;
        }
      }

      // L2 normalize
      return l2Normalize(embedding);
    } catch (e, st) {
      debugPrint('EmbeddingService: Embedding failed: $e');
      debugPrint('EmbeddingService: Stack: $st');
      return null;
    } finally {
      // Always release tensors to prevent memory leaks
      try { inputIdsTensor?.release(); } catch (_) {}
      try { attentionMaskTensor?.release(); } catch (_) {}
      try { tokenTypeIdsTensor?.release(); } catch (_) {}
      try { runOptions?.release(); } catch (_) {}
      if (outputs != null) {
        for (final o in outputs) {
          try { o?.release(); } catch (_) {}
        }
      }
    }
  }

  /// Mean pooling: average token embeddings weighted by attention_mask
  static List<double> meanPool(List<List<double>> tokenEmbeddings, List<int> attentionMask) {
    if (tokenEmbeddings.isEmpty) {
      debugPrint('EmbeddingService: Empty token embeddings in meanPool');
      return List<double>.filled(384, 0.0);
    }
    final hiddenSize = tokenEmbeddings.first.length;
    if (hiddenSize == 0) {
      return List<double>.filled(384, 0.0);
    }

    final result = List<double>.filled(hiddenSize, 0.0);
    double maskSum = 0.0;

    final len = math.min(tokenEmbeddings.length, attentionMask.length);

    for (int i = 0; i < len; i++) {
      final mask = attentionMask[i].toDouble();
      if (mask <= 0) continue; // skip padded tokens
      maskSum += mask;
      final tokenEmb = tokenEmbeddings[i];
      final tokenLen = math.min(tokenEmb.length, hiddenSize);
      for (int j = 0; j < tokenLen; j++) {
        result[j] += tokenEmb[j] * mask;
      }
    }

    if (maskSum > 0) {
      for (int j = 0; j < hiddenSize; j++) {
        result[j] /= maskSum;
      }
    }

    return result;
  }

  /// L2 normalize a vector
  static List<double> l2Normalize(List<double> vec) => l2NormalizePublic(vec);

  /// Public L2 normalize for testing
  static List<double> l2NormalizePublic(List<double> vec) {
    if (vec.isEmpty) return vec;

    double norm = 0.0;
    for (final v in vec) {
      norm += v * v;
    }
    norm = math.sqrt(norm);

    if (norm == 0 || norm.isNaN || norm.isInfinite) return vec;

    return vec.map((v) => v / norm).toList();
  }

  /// Flatten arbitrarily nested lists to `List<double>`
  static List<double> flatten(dynamic data) {
    if (data is double) return [data];
    if (data is num) return [data.toDouble()];
    if (data is List) {
      return data.expand<double>((e) => flatten(e)).toList();
    }
    return [];
  }

  /// Cosine similarity between two normalized vectors.
  /// Since vectors are L2-normalized, cosine = dot product.
  static double cosineSimilarity(List<double> a, List<double> b) {
    if (a.isEmpty || b.isEmpty) return 0.0;
    if (a.length != b.length) {
      debugPrint('EmbeddingService: Dimension mismatch (${a.length} vs ${b.length})');
      return 0.0;
    }
    double dot = 0.0;
    for (int i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
    }
    return dot;
  }


}

class _WorkerInit {
  final SendPort reply;
  final String modelPath;
  final String tokenizerJson;
  const _WorkerInit(this.reply, this.modelPath, this.tokenizerJson);
}

// ignore: non_constant_identifier_names
Future<void> _worker_main(_WorkerInit init) async {
  OrtSession? session;
  final commands = ReceivePort();
  try {
    OrtEnv.instance.init();
    final tokenizer = WordPieceTokenizer()..initFromJson(init.tokenizerJson);
    session = OrtSession.fromFile(File(init.modelPath), OrtSessionOptions());
    init.reply.send(commands.sendPort);
    await for (final msg in commands) {
      if (msg is List && msg.isNotEmpty && msg[0] == 'embed') {
        final out = EmbeddingService.embedSync(session, tokenizer, msg[1] as String);
        (msg[2] as SendPort).send(out);
      } else {
        break;
      }
    }
  } catch (e) {
    init.reply.send('worker error: $e');
  } finally {
    try {
      session?.release();
    } catch (_) {}
    try {
      OrtEnv.instance.release();
    } catch (_) {}
    commands.close();
  }
}

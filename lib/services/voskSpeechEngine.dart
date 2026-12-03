import 'dart:async';
import 'dart:convert';

import 'package:vosk_flutter/vosk_flutter.dart';
import 'package:transcripcion_app/services/speechEngine.dart';

/// Motor 100% offline y gratuito basado en Vosk (Apache 2.0).
/// Reconocimiento en streaming: emite parciales mientras se habla.
class VoskSpeechEngine implements SpeechEngine {
  // Descarga el modelo "vosk-model-small-es-0.42" (~40 MB) y ponlo aquí.
  static const _modelAsset = 'assets/models/vosk-model-small-es-0.42.zip';
  static const _sampleRate = 16000;

  final _vosk = VoskFlutterPlugin.instance();
  final _events = StreamController<SpeechEvent>.broadcast();

  Model? _model;
  Recognizer? _recognizer;
  SpeechService? _service;
  StreamSubscription<String>? _partialSub;
  StreamSubscription<String>? _resultSub;

  // Evita que resultados tardíos "resuciten" texto después de parar.
  bool _listening = false;
  Future<void>? _initFuture;

  @override
  Stream<SpeechEvent> get events => _events.stream;

  @override
  Future<void> init() => _initFuture ??= _init().catchError((Object e) {
        _initFuture = null; // permite reintentar si falló
        throw e;
      });

  Future<void> _init() async {
    final modelPath = await ModelLoader().loadFromAssets(_modelAsset);
    _model = await _vosk.createModel(modelPath);
    _recognizer = await _vosk.createRecognizer(
      model: _model!,
      sampleRate: _sampleRate,
    );
    _service = await _vosk.initSpeechService(_recognizer!);

    _partialSub = _service!.onPartial().listen((json) => _emit(json, false));
    _resultSub = _service!.onResult().listen((json) => _emit(json, true));
  }

  void _emit(String json, bool isFinal) {
    if (!_listening) return;
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      final text = (map[isFinal ? 'text' : 'partial'] as String?)?.trim() ?? '';
      if (text.isNotEmpty || isFinal) {
        _events.add(SpeechEvent(text, isFinal: isFinal));
      }
    } catch (_) {
      // JSON inesperado: se ignora, no debe tumbar la grabación.
    }
  }

  @override
  Future<void> start() async {
    final service = _service;
    if (service == null) throw StateError('El motor no está inicializado');
    _listening = true;
    try {
      await service.start();
    } catch (_) {
      _listening = false;
      rethrow;
    }
  }

  @override
  Future<void> stop() async {
    _listening = false;
    await _service?.stop();
  }

  @override
  Future<void> dispose() async {
    _listening = false;
    await _partialSub?.cancel();
    await _resultSub?.cancel();
    try {
      await _service?.dispose();
    } catch (_) {}
    _recognizer?.dispose();
    _model?.dispose();
    _service = null;
    _recognizer = null;
    _model = null;
    _initFuture = null;
    await _events.close();
  }
}

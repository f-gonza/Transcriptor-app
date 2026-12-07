import 'dart:async';
import 'dart:convert';

import 'package:vosk_flutter/vosk_flutter.dart';
import 'package:transcripcion_app/services/speechEngine.dart';

/// Motor 100% offline y gratuito basado en Vosk (Apache 2.0).
/// Reconocimiento en streaming: emite parciales mientras se habla.
class VoskSpeechEngine implements SpeechEngine {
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
  SpeechLanguage? _loaded;
  Future<void>? _loading;

  @override
  Stream<SpeechEvent> get events => _events.stream;

  @override
  Future<void> load(SpeechLanguage language) {
    // Serializa cargas: si ya hay una en curso, encadena la nueva detrás.
    final previous = _loading ?? Future<void>.value();
    final next = previous.catchError((Object _) {}).then((_) async {
      if (_loaded == language) return;
      await _unload();
      await _load(language);
    });
    _loading = next;
    return next;
  }

  Future<void> _load(SpeechLanguage language) async {
    final modelPath = await ModelLoader().loadFromAssets(language.modelAsset);
    _model = await _vosk.createModel(modelPath);
    _recognizer = await _vosk.createRecognizer(
      model: _model!,
      sampleRate: _sampleRate,
    );
    _service = await _vosk.initSpeechService(_recognizer!);

    _partialSub = _service!.onPartial().listen((json) => _emit(json, false));
    _resultSub = _service!.onResult().listen((json) => _emit(json, true));
    _loaded = language;
  }

  Future<void> _unload() async {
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
    _partialSub = null;
    _resultSub = null;
    _loaded = null;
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
    await (_loading?.catchError((Object _) {}) ?? Future<void>.value());
    await _unload();
    await _events.close();
  }
}

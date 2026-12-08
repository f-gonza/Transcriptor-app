import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:transcripcion_app/services/floatingBubble.dart';
import 'package:transcripcion_app/services/keepAliveService.dart';
import 'package:transcripcion_app/services/permissionsService.dart';
import 'package:transcripcion_app/services/speechEngine.dart';
import 'package:transcripcion_app/services/translationService.dart';
import 'package:transcripcion_app/services/voskSpeechEngine.dart';

/// Estados del grabador. Solo se puede iniciar desde [idle]; el resto son
/// transiciones en curso, y el controlador ignora toques mientras duran
/// (así no hay carreras si el usuario pulsa varias veces).
enum RecorderStatus { idle, loadingModel, starting, recording, stopping }

/// Mensaje para la UI (SnackBar), con acción opcional.
class UiMessage {
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;
  const UiMessage(this.text, {this.actionLabel, this.onAction});
}

class TranscriptionController extends ChangeNotifier {
  TranscriptionController({
    SpeechEngine? engine,
    PermissionsService? permissions,
    KeepAliveService? keepAlive,
    FloatingBubble? bubble,
    TranslationService? translator,
  })  : _engine = engine ?? VoskSpeechEngine(),
        _permissions = permissions ?? PermissionsService(),
        _keepAlive = keepAlive ?? KeepAliveService(),
        _bubble = bubble ?? FloatingBubble(),
        _translator = translator ?? TranslationService();

  final SpeechEngine _engine;
  final PermissionsService _permissions;
  final KeepAliveService _keepAlive;
  final FloatingBubble _bubble;
  final TranslationService _translator;

  final _messages = StreamController<UiMessage>.broadcast();
  StreamSubscription<SpeechEvent>? _engineSub;
  StreamSubscription<String>? _bubbleSub;

  RecorderStatus _status = RecorderStatus.idle;
  SpeechLanguage _language = SpeechLanguage.en;
  bool _engineReady = false;
  bool _floatingEnabled = false;
  bool _disposed = false;
  bool _inForeground = true;

  // Traducción: se guarda aparte, el original nunca se pierde.
  String? _translated;
  bool _showTranslation = false;
  bool _translating = false;
  SpeechLanguage _textLanguage = SpeechLanguage.en; // idioma en que se grabó
  Timer? _errorTimer;

  static const _armedText = 'Burbuja lista: tócala para transcribir';
  static const _recordingText = 'Transcribiendo… toca la burbuja para parar';

  final List<String> _segments = [];
  String _partial = '';

  // ---- Estado expuesto a la UI -------------------------------------------
  RecorderStatus get status => _status;
  bool get isRecording => _status == RecorderStatus.recording;
  bool get isBusy => _status != RecorderStatus.idle && !isRecording;
  bool get floatingEnabled => _floatingEnabled;
  SpeechLanguage get language => _language;

  String get committedText => _segments.join(' ');
  String get partialText => _partial;
  bool get hasText => _segments.isNotEmpty || _partial.isNotEmpty;
  String get fullText => [committedText, _partial].where((s) => s.isNotEmpty).join(' ');

  bool get isTranslating => _translating;
  bool get showingTranslation => _showTranslation && _translated != null;

  /// Lo que se ve en pantalla y lo que copia el botón copiar.
  String get displayText => showingTranslation ? _translated! : fullText;

  /// Etiqueta tipo "EN → ES" cuando se ve la traducción.
  String get translationLabel =>
      '${_textLanguage.short} → ${TranslationService.targetFor(_textLanguage).short}';

  Stream<UiMessage> get messages => _messages.stream;

  // ---- Ciclo de vida -----------------------------------------------------

  /// Llamar una vez al arrancar la app. Precarga el modelo para que la
  /// primera grabación sea inmediata.
  Future<void> init() async {
    _engineSub = _engine.events.listen(_onSpeech);
    _bubbleSub = _bubble.commands.listen(_onBubbleCommand);
    await _ensureEngine();
  }

  Future<bool> _ensureEngine() async {
    if (_engineReady) return true;
    _setStatus(RecorderStatus.loadingModel);
    try {
      await _engine.load(_language);
      _engineReady = true;
      return true;
    } catch (e) {
      debugPrint('Error cargando modelo: $e');
      _fail('No se pudo cargar el modelo de voz.');
      return false;
    } finally {
      if (_status == RecorderStatus.loadingModel) _setStatus(RecorderStatus.idle);
    }
  }

  /// La app pasó a segundo plano. La grabación (si hay) sigue viva gracias
  /// al servicio en primer plano; aquí mostramos la burbuja flotante.
  Future<void> onAppBackgrounded() async {
    _inForeground = false;
    if (_floatingEnabled && await _permissions.hasOverlay()) {
      await _bubble.show();
    }
  }

  /// La app volvió a primer plano: la burbuja sobra.
  Future<void> onAppForegrounded() {
    _inForeground = true;
    return _bubble.hide();
  }

  /// El sistema destruye la app (o se cierra): liberar todo y no dejar
  /// micrófono ni notificación colgados.
  Future<void> shutdown() async {
    if (_disposed) return;
    _disposed = true;
    _errorTimer?.cancel();
    await _bubble.hide();
    try {
      if (_status == RecorderStatus.recording) await _engine.stop();
    } catch (_) {}
    await _keepAlive.stop();
    await _engineSub?.cancel();
    await _bubbleSub?.cancel();
    await _engine.dispose();
    await _messages.close();
  }

  @override
  void dispose() {
    unawaited(shutdown());
    super.dispose();
  }

  // ---- Acciones ----------------------------------------------------------

  Future<void> toggle() => isRecording ? stop() : start();

  Future<void> start() async {
    if (_status != RecorderStatus.idle) return;
    _resetTranslation();
    _textLanguage = _language;
    _setStatus(RecorderStatus.starting);
    try {
      // 1) Permisos
      final mic = await _permissions.ensureMicrophone();
      if (mic != MicResult.granted) {
        _emit(
          mic == MicResult.permanentlyDenied
              ? UiMessage(
                  'El micrófono está bloqueado. Actívalo en Ajustes.',
                  actionLabel: 'Ajustes',
                  onAction: _permissions.openSettings,
                )
              : const UiMessage('Necesito el micrófono para transcribir.'),
        );
        _flashError('Falta el permiso del micrófono. Abre la app.');
        _setStatus(RecorderStatus.idle);
        return;
      }
      // Pedir permisos solo con la app visible: desde la burbuja no hay
      // diálogo posible y la llamada quedaría colgada.
      if (_inForeground) await _permissions.ensureNotifications();

      // 2) Modelo (si el precalentamiento falló, reintenta aquí)
      if (!await _ensureEngine()) {
        _setStatus(RecorderStatus.idle);
        return;
      }
      _setStatus(RecorderStatus.starting);

      // 3) Servicio en primer plano ANTES de abrir el micrófono
      if (!await _keepAlive.start(
        title: 'Transcriptor',
        text: _recordingText,
      )) {
        _fail('Android no permitió iniciar la grabación.');
        _setStatus(RecorderStatus.idle);
        return;
      }
      await _keepAlive.updateText(_recordingText);

      // 4) Motor
      await _engine.start();
      _setStatus(RecorderStatus.recording);
    } catch (e) {
      debugPrint('Error al iniciar: $e');
      await _releaseService();
      _fail('No se pudo iniciar la transcripción.');
      _setStatus(RecorderStatus.idle);
    }
  }

  Future<void> stop() async {
    if (_status != RecorderStatus.recording) return;
    _setStatus(RecorderStatus.stopping);
    try {
      await _engine.stop();
    } catch (e) {
      debugPrint('Error al parar: $e');
    } finally {
      _commitPartial();
      await _releaseService();
      _setStatus(RecorderStatus.idle);
    }
  }

  /// Cambia el idioma de reconocimiento (solo con la grabación parada).
  /// Recarga el modelo; mientras tanto el estado es [RecorderStatus.loadingModel].
  Future<void> setLanguage(SpeechLanguage lang) async {
    if (_status != RecorderStatus.idle || lang == _language) return;
    final previous = _language;
    _language = lang;
    _engineReady = false;
    notifyListeners();
    if (!await _ensureEngine()) {
      // Falló: vuelve al idioma anterior, que sigue funcionando.
      _language = previous;
      _engineReady = false;
      await _ensureEngine();
    }
  }

  void clear() {
    _segments.clear();
    _partial = '';
    _resetTranslation();
    notifyListeners();
  }

  void _resetTranslation() {
    _translated = null;
    _showTranslation = false;
  }

  /// Botón traducir: traduce el texto; si ya se ve la traducción, vuelve
  /// al original. Descarga los modelos la primera vez (necesita internet).
  Future<void> toggleTranslation() async {
    if (_translating || isRecording || !hasText) return;
    if (showingTranslation) {
      _showTranslation = false;
      notifyListeners();
      return;
    }
    final target = TranslationService.targetFor(_textLanguage);
    _translating = true;
    notifyListeners();
    try {
      if (await _translator.ensureModels(_textLanguage, target)) {
        _emit(const UiMessage('Idiomas descargados. Ya traduce sin internet.'));
      }
      _translated = await _translator.translate(
        fullText,
        source: _textLanguage,
        target: target,
      );
      _showTranslation = true;
    } catch (e) {
      debugPrint('Error traduciendo: $e');
      _emit(const UiMessage(
        'No se pudo traducir. La primera vez hace falta internet para bajar el idioma.',
      ));
    } finally {
      _translating = false;
      notifyListeners();
    }
  }

  /// Copia al portapapeles. Devuelve false si no había nada.
  Future<bool> copy() async {
    if (!hasText) return false;
    await Clipboard.setData(ClipboardData(text: displayText));
    return true;
  }

  /// Activa/desactiva la burbuja. Pide el permiso "sobre otras apps" la
  /// primera vez.
  Future<void> setFloatingEnabled(bool enabled) async {
    if (enabled) {
      if (!await _permissions.requestOverlay()) {
        _emit(const UiMessage('Sin el permiso "sobre otras apps" no puedo mostrar la burbuja.'));
        return;
      }
      // Armar el servicio AHORA, con la app visible (ver KeepAliveService).
      if (await _permissions.ensureMicrophone() != MicResult.granted) {
        _emit(const UiMessage('Necesito el micrófono para activar la burbuja.'));
        return;
      }
      await _permissions.ensureNotifications();
      if (!await _keepAlive.start(title: 'Transcriptor', text: _armedText)) {
        _emit(const UiMessage('Android no permitió preparar la burbuja.'));
        return;
      }
      if (!isRecording) await _keepAlive.updateText(_armedText);
      _floatingEnabled = true;
    } else {
      _floatingEnabled = false;
      await _bubble.hide();
      if (_status == RecorderStatus.idle) await _keepAlive.stop();
    }
    notifyListeners();
  }

  // ---- Internos ----------------------------------------------------------

  void _onSpeech(SpeechEvent e) {
    if (e.isFinal) {
      if (e.text.isNotEmpty) _segments.add(_capitalize(e.text));
      _partial = '';
    } else {
      _partial = e.text;
    }
    notifyListeners();
  }

  void _commitPartial() {
    if (_partial.isNotEmpty) {
      _segments.add(_capitalize(_partial));
      _partial = '';
    }
  }

  String _capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  void _onBubbleCommand(String cmd) {
    switch (cmd) {
      case 'toggle':
        unawaited(toggle().catchError((Object e) {
          debugPrint('Error en toggle desde la burbuja: $e');
          _fail('Algo falló. Abre la app.');
        }));
      case 'hello': // la burbuja acaba de abrirse y pide el estado actual
        unawaited(_bubble.pushStatus(_status.name));
    }
  }

  /// Tras grabar: con la burbuja activa el servicio se queda "armado";
  /// sin burbuja se apaga.
  Future<void> _releaseService() async {
    if (_floatingEnabled) {
      await _keepAlive.updateText(_armedText);
    } else {
      await _keepAlive.stop();
    }
  }

  /// Error visible también en segundo plano: SnackBar (si la app se ve),
  /// burbuja en ámbar y texto de la notificación, durante 3 segundos.
  void _fail(String message) {
    _emit(UiMessage(message));
    _flashError(message);
  }

  void _flashError(String message) {
    unawaited(_bubble.pushStatus('error'));
    unawaited(_keepAlive.updateText(message));
    _errorTimer?.cancel();
    _errorTimer = Timer(const Duration(seconds: 3), () {
      if (_disposed) return;
      unawaited(_bubble.pushStatus(_status.name));
      unawaited(_keepAlive.updateText(isRecording ? _recordingText : _armedText));
    });
  }

  void _setStatus(RecorderStatus s) {
    _status = s;
    unawaited(_bubble.pushStatus(s.name));
    notifyListeners();
  }

  void _emit(UiMessage m) {
    if (!_messages.isClosed) _messages.add(m);
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }
}

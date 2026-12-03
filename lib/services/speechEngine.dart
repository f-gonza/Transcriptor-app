/// Contrato del motor de transcripción.
///
/// La UI y el controlador solo conocen esta interfaz, así que mañana puedes
/// cambiar Vosk por otro motor offline (sherpa-onnx, whisper.cpp...) o por una
/// fuente de audio distinta (audio del sistema) sin tocar nada más.
class SpeechEvent {
  final String text;
  final bool isFinal;
  const SpeechEvent(this.text, {required this.isFinal});
}

abstract class SpeechEngine {
  /// Texto parcial (mientras habla) y final (al detectar pausa).
  Stream<SpeechEvent> get events;

  /// Carga el modelo en memoria. Es lenta (segundos): llamar una sola vez.
  Future<void> init();

  Future<void> start();
  Future<void> stop();
  Future<void> dispose();
}

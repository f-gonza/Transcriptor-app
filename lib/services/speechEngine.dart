/// Contrato del motor de transcripción.
///
/// La UI y el controlador solo conocen esta interfaz, así que mañana puedes
/// cambiar Vosk por otro motor offline (sherpa-onnx, whisper.cpp...) o por una
/// fuente de audio distinta (audio del sistema) sin tocar nada más.
/// Idiomas soportados. Para agregar uno: baja su modelo Vosk desde
/// https://alphacephei.com/vosk/models, ponlo en assets/models/ y añade
/// una entrada aquí.
enum SpeechLanguage {
  es('Español', 'ES', 'assets/models/vosk-model-small-es-0.42.zip'),
  en('English', 'EN', 'assets/models/vosk-model-small-en-us-0.15.zip');

  final String label;
  final String short;
  final String modelAsset;
  const SpeechLanguage(this.label, this.short, this.modelAsset);
}

class SpeechEvent {
  final String text;
  final bool isFinal;
  const SpeechEvent(this.text, {required this.isFinal});
}

abstract class SpeechEngine {
  /// Texto parcial (mientras habla) y final (al detectar pausa).
  Stream<SpeechEvent> get events;

  /// Carga el modelo del idioma en memoria (lento: segundos). Si ya está
  /// cargado ese idioma no hace nada; si es otro, descarga el anterior.
  /// No llamar mientras se graba.
  Future<void> load(SpeechLanguage language);

  Future<void> start();
  Future<void> stop();
  Future<void> dispose();
}

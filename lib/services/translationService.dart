import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:transcripcion_app/services/speechEngine.dart';

/// Traducción gratuita y en el dispositivo (Google ML Kit).
/// Cada idioma es un modelo de ~30 MB que se descarga UNA vez (requiere
/// internet esa vez); después traduce sin conexión.
class TranslationService {
  final _models = OnDeviceTranslatorModelManager();

  static TranslateLanguage _map(SpeechLanguage l) => switch (l) {
        SpeechLanguage.en => TranslateLanguage.english,
        SpeechLanguage.es => TranslateLanguage.spanish,
      };

  /// Idioma al que se traduce: el "otro" de la pareja ES/EN.
  static SpeechLanguage targetFor(SpeechLanguage source) =>
      source == SpeechLanguage.en ? SpeechLanguage.es : SpeechLanguage.en;

  /// Devuelve true si hubo que descargar algún modelo.
  Future<bool> ensureModels(SpeechLanguage source, SpeechLanguage target) async {
    var downloaded = false;
    for (final l in [source, target]) {
      final code = _map(l).bcpCode;
      if (!await _models.isModelDownloaded(code)) {
        downloaded = true;
        final ok = await _models.downloadModel(code, isWifiRequired: false);
        if (!ok) throw StateError('No se pudo descargar el modelo $code');
      }
    }
    return downloaded;
  }

  Future<String> translate(
    String text, {
    required SpeechLanguage source,
    required SpeechLanguage target,
  }) async {
    final translator = OnDeviceTranslator(
      sourceLanguage: _map(source),
      targetLanguage: _map(target),
    );
    try {
      return await translator.translateText(text);
    } finally {
      await translator.close();
    }
  }
}

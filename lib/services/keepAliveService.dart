import 'package:flutter_foreground_task/flutter_foreground_task.dart';

/// Servicio en primer plano (tipo "microphone").
///
/// Sin él, Android congela o mata la app unos segundos después de que el
/// usuario la deja, y corta el acceso al micrófono. Con él, se muestra una
/// notificación persistente y la transcripción sigue en segundo plano.
/// (Vosk graba por su cuenta; este servicio solo mantiene vivo el proceso.)
@pragma('vm:entry-point')
void keepAliveCallback() {
  FlutterForegroundTask.setTaskHandler(_NoopTaskHandler());
}

class _NoopTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {}
}

class KeepAliveService {
  bool _initialized = false;

  void _ensureInit() {
    if (_initialized) return;
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'transcriptor_recording',
        channelName: 'Transcripción en curso',
        channelDescription: 'Se muestra mientras la app está transcribiendo.',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
      ),
      iosNotificationOptions: const IOSNotificationOptions(),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.nothing(),
        allowWakeLock: true,
      ),
    );
    _initialized = true;
  }

  /// Devuelve false si Android rechazó arrancar el servicio.
  ///
  /// IMPORTANTE (Android 14+): un servicio de tipo micrófono solo puede
  /// arrancarse con la app visible. Por eso el controlador lo arranca
  /// "armado" al activar la burbuja (app abierta), y desde la burbuja solo
  /// se abre/cierra el micrófono, sin tocar el servicio.
  Future<bool> start({
    String title = 'Transcriptor',
    String text = 'Toca para volver a la app',
  }) async {
    _ensureInit();
    if (await FlutterForegroundTask.isRunningService) return true;
    final result = await FlutterForegroundTask.startService(
      serviceId: 4242,
      serviceTypes: [ForegroundServiceTypes.microphone],
      notificationTitle: title,
      notificationText: text,
      callback: keepAliveCallback,
    );
    return result is ServiceRequestSuccess;
  }

  /// Cambia el texto de la notificación (estado visible sin abrir la app).
  Future<void> updateText(String text) async {
    try {
      if (await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.updateService(
          notificationTitle: 'Transcriptor',
          notificationText: text,
        );
      }
    } catch (_) {}
  }

  Future<void> stop() async {
    if (await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.stopService();
    }
  }
}

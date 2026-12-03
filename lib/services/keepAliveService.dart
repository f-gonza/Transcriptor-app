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
  Future<bool> start() async {
    _ensureInit();
    if (await FlutterForegroundTask.isRunningService) return true;
    final result = await FlutterForegroundTask.startService(
      serviceId: 4242,
      serviceTypes: [ForegroundServiceTypes.microphone],
      notificationTitle: 'Transcribiendo audio',
      notificationText: 'Toca para volver a la app',
      callback: keepAliveCallback,
    );
    return result is ServiceRequestSuccess;
  }

  Future<void> stop() async {
    if (await FlutterForegroundTask.isRunningService) {
      await FlutterForegroundTask.stopService();
    }
  }
}

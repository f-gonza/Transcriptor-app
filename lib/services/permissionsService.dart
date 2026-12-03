import 'package:flutter/services.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

enum MicResult { granted, denied, permanentlyDenied }

class PermissionsService {
  static const MethodChannel _channel = MethodChannel(
    'com.example.transcripcion_app/permissions',
  );

  Future<MicResult> ensureMicrophone() async {
    final alreadyGranted =
        await _channel.invokeMethod<bool>('checkMicrophonePermission') ?? false;
    if (alreadyGranted) return MicResult.granted;

    final granted =
        await _channel.invokeMethod<bool>('requestMicrophonePermission') ??
        false;
    if (granted) return MicResult.granted;

    final permanentlyDenied =
        await _channel.invokeMethod<bool>('isMicrophonePermanentlyDenied') ??
        false;
    if (permanentlyDenied) return MicResult.permanentlyDenied;

    return MicResult.denied;
  }

  Future<void> ensureNotifications() async {
    final granted =
        await _channel.invokeMethod<bool>('checkNotificationPermission') ??
        true;
    if (!granted) {
      await _channel.invokeMethod<bool>('requestNotificationPermission');
    }
  }

  Future<bool> hasOverlay() => FlutterOverlayWindow.isPermissionGranted();

  Future<bool> requestOverlay() async {
    if (await hasOverlay()) return true;
    return (await FlutterOverlayWindow.requestPermission()) ?? false;
  }

  Future<void> openSettings() async {
    await _channel.invokeMethod<void>('openAppSettings');
  }
}

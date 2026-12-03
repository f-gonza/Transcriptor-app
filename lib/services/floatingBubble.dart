import 'dart:async';

import 'package:flutter_overlay_window/flutter_overlay_window.dart';

/// Lado "app principal" de la burbuja flotante.
///
/// La burbuja corre en un motor Flutter aparte (otro isolate), por eso NO
/// tiene lógica: solo manda comandos ('hello', 'toggle') y recibe el estado.
/// Toda la lógica (micrófono, modelo, texto) vive en el controlador.
class FloatingBubble {
  Future<bool> get isActive => FlutterOverlayWindow.isActive();

  /// Comandos que llegan desde la burbuja.
  Stream<String> get commands => FlutterOverlayWindow.overlayListener
      .where((m) => m is String)
      .map((m) => m as String);

  Future<void> show() async {
    if (await isActive) return;
    await FlutterOverlayWindow.showOverlay(
      width: 160,
      height: 160,
      enableDrag: true,
      alignment: OverlayAlignment.centerRight,
      positionGravity: PositionGravity.auto,
      flag: OverlayFlag.defaultFlag,
      overlayTitle: 'Transcriptor',
      overlayContent: 'Burbuja de transcripción activa',
    );
  }

  Future<void> hide() async {
    if (await isActive) await FlutterOverlayWindow.closeOverlay();
  }

  Future<void> pushStatus(String status) async {
    if (!await isActive) return;
    await FlutterOverlayWindow.shareData({'status': status});
  }
}

import 'package:flutter/material.dart';
import 'package:transcripcion_app/app.dart';

// La burbuja flotante necesita su punto de entrada en el archivo principal
// para que el plugin lo encuentre; reexportamos el de overlayBubble.dart.
import 'package:transcripcion_app/overlay/overlayBubble.dart' as overlay;

void main() => runApp(const MyApp());

@pragma('vm:entry-point')
void overlayMain() => overlay.runOverlayApp();

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return App();
  }
}

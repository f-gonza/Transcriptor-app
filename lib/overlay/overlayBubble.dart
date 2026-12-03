import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

/// Arranca la burbuja (motor Flutter separado de la app). Lo invoca
/// `overlayMain` de main.dart, que es el entry point que busca el plugin.
void runOverlayApp() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    color: Colors.transparent,
    home: OverlayBubble(),
  ));
}

/// UI tonta: muestra el estado que le manda la app y le avisa cuando
/// el usuario la toca.
class OverlayBubble extends StatefulWidget {
  const OverlayBubble({super.key});

  @override
  State<OverlayBubble> createState() => _OverlayBubbleState();
}

class _OverlayBubbleState extends State<OverlayBubble> {
  StreamSubscription<dynamic>? _sub;
  String _status = 'idle';

  @override
  void initState() {
    super.initState();
    _sub = FlutterOverlayWindow.overlayListener.listen((msg) {
      if (msg is Map && msg['status'] is String) {
        setState(() => _status = msg['status'] as String);
      }
    });
    FlutterOverlayWindow.shareData('hello'); // pide el estado actual
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recording = _status == 'recording';
    final busy = _status == 'loadingModel' || _status == 'starting' || _status == 'stopping';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: GestureDetector(
          onTap: busy ? null : () => FlutterOverlayWindow.shareData('toggle'),
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFFBC1E5),
              border: Border.all(
                color: recording ? Colors.red : const Color(0xFFDA8DB8),
                width: 5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: busy
                ? const Padding(
                    padding: EdgeInsets.all(22),
                    child: CircularProgressIndicator(strokeWidth: 3, color: Color(0xFFA23965)),
                  )
                : Icon(
                    recording ? Icons.stop_rounded : Icons.mic,
                    color: recording ? Colors.red : const Color(0xFFA23965),
                    size: 36,
                  ),
          ),
        ),
      ),
    );
  }
}

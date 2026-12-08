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
///
/// Apariencia:
///  - reposo:    rosa con micrófono
///  - grabando:  rojo con icono de parar y un aro que palpita
///  - ocupada:   rosa con ruedita (cargando modelo / iniciando / parando)
///  - error:     ámbar con "!" durante unos segundos
class OverlayBubble extends StatefulWidget {
  const OverlayBubble({super.key});

  @override
  State<OverlayBubble> createState() => _OverlayBubbleState();
}

class _OverlayBubbleState extends State<OverlayBubble>
    with SingleTickerProviderStateMixin {
  static const _pink = Color(0xFFFBC1E5);
  static const _pinkBorder = Color(0xFFDA8DB8);
  static const _wine = Color(0xFFA23965);
  static const _red = Color(0xFFE53935);
  static const _amber = Color(0xFFFFB300);

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  StreamSubscription<dynamic>? _sub;
  String _status = 'idle';

  @override
  void initState() {
    super.initState();
    _sub = FlutterOverlayWindow.overlayListener.listen((msg) {
      if (msg is Map && msg['status'] is String) {
        _setStatus(msg['status'] as String);
      }
    });
    FlutterOverlayWindow.shareData('hello'); // pide el estado actual
  }

  void _setStatus(String status) {
    if (!mounted) return;
    setState(() => _status = status);
    if (status == 'recording') {
      _pulse.repeat();
    } else {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final recording = _status == 'recording';
    final error = _status == 'error';
    final busy = _status == 'loadingModel' ||
        _status == 'starting' ||
        _status == 'stopping';

    final Color fill = recording ? _red : (error ? _amber : _pink);
    final Color border = recording || error ? Colors.white : _pinkBorder;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: busy ? null : () => FlutterOverlayWindow.shareData('toggle'),
          child: SizedBox(
            width: 140,
            height: 140,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Aro que palpita solo mientras graba.
                if (recording)
                  AnimatedBuilder(
                    animation: _pulse,
                    builder: (_, __) => Container(
                      width: 72 + 56 * _pulse.value,
                      height: 72 + 56 * _pulse.value,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _red.withValues(alpha: 0.35 * (1 - _pulse.value)),
                      ),
                    ),
                  ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: fill,
                    border: Border.all(color: border, width: 5),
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
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            color: _wine,
                          ),
                        )
                      : Icon(
                          recording
                              ? Icons.stop_rounded
                              : (error ? Icons.priority_high_rounded : Icons.mic),
                          color: recording || error ? Colors.white : _wine,
                          size: 36,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

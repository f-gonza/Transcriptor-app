import 'package:flutter/material.dart';
import 'package:transcripcion_app/controllers/transcriptionController.dart';
import 'package:transcripcion_app/controllers/transcriptionScope.dart';
import 'package:transcripcion_app/pages/homePage.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
  late final TranscriptionController _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = TranscriptionController()..init();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused: // el usuario salió de la app
        _controller.onAppBackgrounded();
      case AppLifecycleState.resumed: // volvió
        _controller.onAppForegrounded();
      case AppLifecycleState.detached: // el sistema la destruye
        _controller.shutdown();
      case AppLifecycleState.inactive: // diálogos de permisos, etc.: ignorar
      case AppLifecycleState.hidden:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TranscriptionScope(
      controller: _controller,
      child: MaterialApp(home: Homepage()),
    );
  }
}

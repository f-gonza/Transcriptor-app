import 'dart:async';

import 'package:flutter/material.dart';
import 'package:transcripcion_app/cards/recordingCard.dart';
import 'package:transcripcion_app/cards/textCard.dart';
import 'package:transcripcion_app/controllers/transcriptionController.dart';
import 'package:transcripcion_app/services/speechEngine.dart';
import 'package:transcripcion_app/controllers/transcriptionScope.dart';
import 'package:flutter_svg/flutter_svg.dart';

class Homescreen extends StatefulWidget {
  const Homescreen({super.key});

  @override
  State<Homescreen> createState() => _HomescreenState();
}

class _HomescreenState extends State<Homescreen> {
  StreamSubscription<UiMessage>? _msgSub;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _msgSub ??= TranscriptionScope.read(context).messages.listen(_showMessage);
  }

  void _showMessage(UiMessage m) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(m.text),
      action: m.actionLabel == null
          ? null
          : SnackBarAction(label: m.actionLabel!, onPressed: m.onAction ?? () {}),
    ));
  }

  @override
  void dispose() {
    _msgSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = TranscriptionScope.of(context);

    return Stack(
      children: [
        Positioned(
          right: 0,
          child: Opacity(
            opacity: 1,
            child: SvgPicture.asset('assets/images/rosa.svg', width: 140),
          ),
        ),
        Positioned(
          left: 8,
          top: 8,
          child: IconButton(
            tooltip: 'Burbuja flotante',
            onPressed: () => controller.setFloatingEnabled(!controller.floatingEnabled),
            icon: Icon(
              controller.floatingEnabled ? Icons.bubble_chart : Icons.bubble_chart_outlined,
              color: Colors.white,
              size: 30,
            ),
          ),
        ),
        Positioned(
          left: 56,
          top: 12,
          child: Row(
            children: [
              for (final lang in SpeechLanguage.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(lang.short),
                    selected: controller.language == lang,
                    // Solo se puede cambiar con la grabación parada.
                    onSelected: controller.status == RecorderStatus.idle
                        ? (_) => controller.setLanguage(lang)
                        : null,
                    selectedColor: const Color(0xFFFBC1E5),
                    labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
        ),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [Recordingcard(), Textcard()],
        ),
      ],
    );
  }
}

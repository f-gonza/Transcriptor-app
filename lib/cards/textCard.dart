import 'package:flutter/material.dart';
import 'package:transcripcion_app/controllers/transcriptionScope.dart';

class Textcard extends StatefulWidget {
  const Textcard({super.key});

  @override
  State<Textcard> createState() => _TextcardState();
}

class _TextcardState extends State<Textcard> {
  @override
  Widget build(BuildContext context) {
    final c = TranscriptionScope.of(context);

    return Padding(
      padding: EdgeInsetsGeometry.all(30),
      child: Container(
        height: 500,
        decoration: BoxDecoration(
          color: Color(0xFFFBC1E5), //FBC1E5
          border: Border.all(color: Color(0xFFDA8DB8), width: 5),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 12,
              spreadRadius: 0,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (c.showingTranslation)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Chip(
                    label: Text('Traducción ${c.translationLabel}'),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ),
            // Texto transcrito: se queda pegado abajo (reverse) para ver
            // siempre lo último. Lo parcial va en gris cursiva.
            Expanded(
              child: SingleChildScrollView(
                reverse: true,
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: c.hasText
                      ? Text.rich(
                          TextSpan(
                            style: const TextStyle(fontSize: 18, color: Colors.black87),
                            children: [
                              if (c.showingTranslation)
                                TextSpan(text: c.displayText)
                              else ...[
                                TextSpan(text: c.committedText),
                                if (c.committedText.isNotEmpty && c.partialText.isNotEmpty)
                                  const TextSpan(text: ' '),
                                TextSpan(
                                  text: c.partialText,
                                  style: const TextStyle(
                                    fontStyle: FontStyle.italic,
                                    color: Colors.black45,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        )
                      : const Text(
                          'Pulsa grabar y reproduce un audio.\nEl texto aparecerá aquí.',
                          style: TextStyle(fontSize: 16, color: Colors.black45),
                        ),
                ),
              ),
            ),

            Container(
              padding: EdgeInsets.symmetric(horizontal: 20),
              height: 80.0,
              decoration: BoxDecoration(
                color: const Color.fromARGB(59, 0, 0, 0),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(25),
                  bottomRight: Radius.circular(25),
                ),

                //En ese contenedor iria el texto que se va transcribiendo
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    padding: EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Color(0xFFA23965),
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: IconButton(
                      onPressed: c.hasText && !c.isRecording ? c.clear : null,
                      icon: Icon(Icons.delete_outline, color: Colors.white),
                    ),
                  ),
                  SizedBox(width: 20),
                  Container(
                    padding: EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Color(0xFFA23965),
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: IconButton(
                      onPressed: c.hasText && !c.isRecording && !c.isTranslating
                          ? c.toggleTranslation
                          : null,
                      tooltip: c.showingTranslation ? 'Ver original' : 'Traducir',
                      icon: c.isTranslating
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Icon(
                              c.showingTranslation ? Icons.undo : Icons.translate,
                              color: Colors.white,
                            ),
                    ),
                  ),
                  SizedBox(width: 20),
                  Container(
                    padding: EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Color(0xFFA23965),
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: IconButton(
                      onPressed: c.hasText
                          ? () async {
                              final messenger = ScaffoldMessenger.of(context);
                              if (await c.copy()) {
                                messenger.hideCurrentSnackBar();
                                messenger.showSnackBar(
                                  const SnackBar(content: Text('Texto copiado')),
                                );
                              }
                            }
                          : null,
                      icon: Icon(Icons.copy, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:transcripcion_app/controllers/transcriptionController.dart';
import 'package:transcripcion_app/controllers/transcriptionScope.dart';

class Recordingcard extends StatefulWidget {
  const Recordingcard({super.key});

  @override
  State<Recordingcard> createState() => _RecordingcardState();
}

class _RecordingcardState extends State<Recordingcard> {
  @override
  Widget build(BuildContext context) {
    final c = TranscriptionScope.of(context);
    final recording = c.isRecording;
    final loading = c.status == RecorderStatus.loadingModel;
    final canRecord = c.status == RecorderStatus.idle;

    return Padding(
      padding: EdgeInsetsGeometry.all(30),
      child: Container(
        padding: EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: Color(0xFFFBC1E5), //FBC1E5
          border: Border.all(color: Color(0xFFDA8DB8), width: 5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 12,
              spreadRadius: 0,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            if (loading)
              const SizedBox(
                width: 50,
                height: 50,
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: CircularProgressIndicator(color: Color(0xFFA23965)),
                ),
              )
            else
              IconButton(
                onPressed: canRecord ? c.start : null,
                icon: Icon(
                  Icons.fiber_manual_record,
                  color: canRecord ? Colors.red : Colors.grey,
                  size: 50,
                ),
              ),
            SizedBox(),
            IconButton(
              onPressed: recording ? c.stop : null,
              icon: Icon(
                Icons.stop_circle_outlined,
                color: recording ? Colors.red : Colors.grey,
                size: 50,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

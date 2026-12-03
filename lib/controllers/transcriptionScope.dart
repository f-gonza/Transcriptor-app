import 'package:flutter/widgets.dart';
import 'package:transcripcion_app/controllers/transcriptionController.dart';

/// Inyecta el controlador en el árbol (sin dependencias externas).
class TranscriptionScope extends InheritedNotifier<TranscriptionController> {
  const TranscriptionScope({
    super.key,
    required TranscriptionController controller,
    required super.child,
  }) : super(notifier: controller);

  /// Se suscribe: el widget se reconstruye cuando cambia el estado.
  static TranscriptionController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TranscriptionScope>()!.notifier!;

  /// Solo lectura: no reconstruye (para llamar acciones o suscribir streams).
  static TranscriptionController read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<TranscriptionScope>()!.notifier!;
}

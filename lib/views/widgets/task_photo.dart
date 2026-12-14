import 'package:material_ui/material_ui.dart';

import '../../services/cloudinary_service.dart';

/// Foto de la tarea con indicador de carga y mensaje si no se puede mostrar.
class TaskPhoto extends StatelessWidget {
  final String url;
  final double height;

  const TaskPhoto({super.key, required this.url, this.height = 220});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        CloudinaryService.optimizedUrl(url),
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        semanticLabel: 'Foto de la tarea',
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return SizedBox(
            height: height,
            child: const Center(child: CircularProgressIndicator()),
          );
        },
        errorBuilder: (context, error, stackTrace) => Container(
          height: height,
          color: colors.surfaceContainerHighest,
          alignment: Alignment.center,
          child: const Text('No se pudo cargar la foto'),
        ),
      ),
    );
  }
}

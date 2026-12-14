import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/task.dart';
import '../viewmodels/task_list_view_model.dart';
import 'widgets/osm_layers.dart';
import 'widgets/task_photo.dart';
import 'location_picker_screen.dart';

/// Detalle de una tarea: datos, foto y ubicación.
///
/// Se abre con la ruta `/tarea/:id` y lee la tarea del ViewModel, así que
/// siempre muestra la versión más reciente.
class TaskDetailScreen extends StatelessWidget {
  final String taskId;

  /// false solo en las pruebas, para no descargar teselas.
  final bool loadTiles;

  const TaskDetailScreen({
    super.key,
    required this.taskId,
    this.loadTiles = true,
  });

  Future<void> _edit(BuildContext context, Task task) async {
    final viewModel = context.read<TaskListViewModel>();
    final result = await context.push<Task>('/tarea/nueva', extra: task);
    if (result != null) await viewModel.updateTask(result);
  }

  String _formatDate(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day/$month/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TaskListViewModel>();
    final task = viewModel.taskById(taskId);

    if (task == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detalle de la tarea')),
        body: Center(
          child: viewModel.loading
              ? const CircularProgressIndicator()
              : const Text('No se encontró la tarea'),
        ),
      );
    }

    final isFavorite = viewModel.isFavorite(task.id);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de la tarea'),
        actions: [
          IconButton(
            icon: Icon(
              isFavorite ? Icons.star : Icons.star_border,
              color: isFavorite ? Colors.amber : null,
            ),
            tooltip: isFavorite ? 'Quitar de favoritas' : 'Marcar como favorita',
            onPressed: () => viewModel.toggleFavorite(task.id),
          ),
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Editar',
            onPressed: () => _edit(context, task),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            task.title,
            style: textTheme.headlineSmall?.copyWith(
              decoration: task.completed ? TextDecoration.lineThrough : null,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(
                avatar: const Icon(Icons.calendar_today, size: 18),
                label: Text(_formatDate(task.dueDate)),
              ),
              Chip(
                avatar: Icon(Icons.flag, size: 18, color: task.priority.color),
                label: Text('Prioridad ${task.priority.label.toLowerCase()}'),
              ),
              Chip(
                avatar: Icon(
                  task.completed
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  size: 18,
                ),
                label: Text(task.completed ? 'Completada' : 'Pendiente'),
              ),
            ],
          ),
          if (task.description.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(task.description, style: textTheme.bodyLarge),
          ],
          if (task.hasPhoto) ...[
            const SizedBox(height: 24),
            Text('Foto', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            TaskPhoto(url: task.photoUrl!),
          ],
          if (task.hasLocation) ...[
            const SizedBox(height: 24),
            Text('Ubicación', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            _LocationPreview(
              point: LatLng(task.latitude!, task.longitude!),
              color: task.priority.color,
              loadTiles: loadTiles,
            ),
          ],
        ],
      ),
    );
  }
}

/// Mapa pequeño (solo de vista) con el marcador de la tarea.
class _LocationPreview extends StatelessWidget {
  final LatLng point;
  final Color color;
  final bool loadTiles;

  const _LocationPreview({
    required this.point,
    required this.color,
    required this.loadTiles,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 200,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: point,
                initialZoom: 16,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.none,
                ),
              ),
              children: [
                if (loadTiles) osmTileLayer(),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: point,
                      width: 40,
                      height: 40,
                      alignment: Alignment.topCenter,
                      child: TaskPin(color: color),
                    ),
                  ],
                ),
                osmAttribution(),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(formatLatLng(point)),
      ],
    );
  }
}

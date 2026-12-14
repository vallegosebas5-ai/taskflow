import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../models/task.dart';
import '../repositories/favorites_repository.dart';
import '../widgets/osm_layers.dart';
import '../widgets/task_photo.dart';
import 'location_picker_screen.dart';
import 'task_form_screen.dart';

/// Detalle de una tarea: datos, foto y ubicación.
///
/// Devuelve con `Navigator.pop` la tarea editada, o `null` si no cambió.
class TaskDetailScreen extends StatefulWidget {
  final Task task;
  final FavoritesRepository favoritesRepository;

  /// false solo en las pruebas, para no descargar teselas.
  final bool loadTiles;

  const TaskDetailScreen({
    super.key,
    required this.task,
    required this.favoritesRepository,
    this.loadTiles = true,
  });

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  late Task _task;
  bool _edited = false;
  bool _isFavorite = false;

  @override
  void initState() {
    super.initState();
    _task = widget.task;
    _loadFavorite();
  }

  Future<void> _loadFavorite() async {
    try {
      final favorite = await widget.favoritesRepository.isFavorite(_task.id);
      if (mounted) setState(() => _isFavorite = favorite);
    } catch (_) {
      // Sin base local se muestra la estrella vacía.
    }
  }

  Future<void> _toggleFavorite() async {
    try {
      final favorite = await widget.favoritesRepository.toggleFavorite(
        _task.id,
      );
      if (mounted) setState(() => _isFavorite = favorite);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo guardar la favorita')),
      );
    }
  }

  Future<void> _edit() async {
    final result = await Navigator.of(context).push<Task>(
      MaterialPageRoute(builder: (_) => TaskFormScreen(task: _task)),
    );
    if (result == null) return;
    setState(() {
      _task = result;
      _edited = true;
    });
  }

  String _formatDate(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day/$month/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final task = _task;
    final textTheme = Theme.of(context).textTheme;

    return PopScope<Task?>(
      canPop: false,
      // Al volver atrás se devuelve la tarea si se editó.
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_edited ? _task : null);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Detalle de la tarea'),
          actions: [
            IconButton(
              icon: Icon(
                _isFavorite ? Icons.star : Icons.star_border,
                color: _isFavorite ? Colors.amber : null,
              ),
              tooltip: _isFavorite
                  ? 'Quitar de favoritas'
                  : 'Marcar como favorita',
              onPressed: _toggleFavorite,
            ),
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Editar',
              onPressed: _edit,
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
                  avatar: Icon(
                    Icons.flag,
                    size: 18,
                    color: task.priority.color,
                  ),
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
                loadTiles: widget.loadTiles,
              ),
            ],
          ],
        ),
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

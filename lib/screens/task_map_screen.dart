import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../models/task.dart';
import '../widgets/osm_layers.dart';

/// Mapa de OpenStreetMap con un marcador por cada tarea que tiene ubicación.
/// Al tocar un marcador se abre el detalle de la tarea.
class TaskMapScreen extends StatefulWidget {
  /// Devuelve la lista actual de tareas (se vuelve a leer al regresar
  /// del detalle, por si la tarea cambió).
  final List<Task> Function() tasks;

  /// Abre el detalle de la tarea tocada.
  final Future<void> Function(Task task) onOpenTask;

  /// false solo en las pruebas, para no descargar teselas.
  final bool loadTiles;

  const TaskMapScreen({
    super.key,
    required this.tasks,
    required this.onOpenTask,
    this.loadTiles = true,
  });

  @override
  State<TaskMapScreen> createState() => _TaskMapScreenState();
}

class _TaskMapScreenState extends State<TaskMapScreen> {
  Future<void> _open(Task task) async {
    await widget.onOpenTask(task);
    // Al volver, se redibuja con los datos actualizados.
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final located = widget.tasks().where((t) => t.hasLocation).toList();
    final points = [for (final t in located) LatLng(t.latitude!, t.longitude!)];

    return Scaffold(
      appBar: AppBar(title: const Text('Mapa de tareas')),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: points.isEmpty ? defaultMapCenter : points.first,
              initialZoom: 13,
              // Encuadra todos los marcadores al abrir el mapa.
              initialCameraFit: points.length > 1
                  ? CameraFit.coordinates(
                      coordinates: points,
                      padding: const EdgeInsets.all(64),
                      maxZoom: 16,
                    )
                  : null,
            ),
            children: [
              if (widget.loadTiles) osmTileLayer(),
              MarkerLayer(
                markers: [
                  for (final task in located)
                    Marker(
                      key: ValueKey('marker-${task.id}'),
                      point: LatLng(task.latitude!, task.longitude!),
                      width: 44,
                      height: 44,
                      alignment: Alignment.topCenter,
                      child: Tooltip(
                        message: task.title,
                        child: GestureDetector(
                          onTap: () => _open(task),
                          child: TaskPin(
                            color: task.completed
                                ? Colors.grey
                                : task.priority.color,
                            size: 44,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              osmAttribution(),
            ],
          ),
          if (located.isEmpty)
            const Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Ninguna tarea tiene ubicación todavía. Agrégala al '
                    'crear o editar una tarea.',
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

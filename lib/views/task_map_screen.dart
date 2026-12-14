import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/task.dart';
import '../viewmodels/task_list_view_model.dart';
import 'widgets/osm_layers.dart';

/// Mapa de OpenStreetMap con un marcador por cada tarea que tiene ubicación.
/// Al tocar un marcador se abre el detalle de la tarea (`/tarea/:id`).
class TaskMapScreen extends StatelessWidget {
  /// false solo en las pruebas, para no descargar teselas.
  final bool loadTiles;

  const TaskMapScreen({super.key, this.loadTiles = true});

  @override
  Widget build(BuildContext context) {
    final tasks = context.watch<TaskListViewModel>().tasks;
    final located = tasks.where((t) => t.hasLocation).toList();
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
              if (loadTiles) osmTileLayer(),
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
                          onTap: () => context.push('/tarea/${task.id}'),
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

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../services/location_service.dart';
import '../widgets/osm_layers.dart';

/// Pantalla para elegir la ubicación de una tarea tocando el mapa.
/// Devuelve el [LatLng] elegido con `Navigator.pop`.
class LocationPickerScreen extends StatefulWidget {
  /// Ubicación ya guardada en la tarea (si la tiene).
  final LatLng? initialLocation;

  /// false solo en las pruebas, para no descargar teselas.
  final bool loadTiles;

  const LocationPickerScreen({
    super.key,
    this.initialLocation,
    this.loadTiles = true,
  });

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  final _mapController = MapController();
  final _locationService = LocationService();
  LatLng? _selected;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialLocation;
  }

  Future<void> _useMyLocation() async {
    setState(() => _locating = true);
    try {
      final point = await _locationService.getCurrentLocation();
      if (!mounted) return;
      setState(() => _selected = point);
      _mapController.move(point, 16);
    } on LocationException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;

    return Scaffold(
      appBar: AppBar(title: const Text('Elegir ubicación')),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: widget.initialLocation ?? defaultMapCenter,
              initialZoom: widget.initialLocation != null ? 16 : 13,
              onTap: (_, point) => setState(() => _selected = point),
            ),
            children: [
              if (widget.loadTiles) osmTileLayer(),
              if (selected != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: selected,
                      width: 48,
                      height: 48,
                      alignment: Alignment.topCenter,
                      child: TaskPin(
                        color: Theme.of(context).colorScheme.primary,
                        size: 48,
                      ),
                    ),
                  ],
                ),
              osmAttribution(),
            ],
          ),
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  selected == null
                      ? 'Toca el mapa para marcar dónde se hace la tarea.'
                      : 'Ubicación: ${formatLatLng(selected)}',
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Usar mi ubicación',
        onPressed: _locating ? null : _useMyLocation,
        child: _locating
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.my_location),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: selected == null
                ? null
                : () => Navigator.of(context).pop(selected),
            icon: const Icon(Icons.check),
            label: const Text('Usar esta ubicación'),
          ),
        ),
      ),
    );
  }
}

/// Texto corto con la latitud y longitud (5 decimales ≈ 1 metro).
String formatLatLng(LatLng point) =>
    '${point.latitude.toStringAsFixed(5)}, '
    '${point.longitude.toStringAsFixed(5)}';

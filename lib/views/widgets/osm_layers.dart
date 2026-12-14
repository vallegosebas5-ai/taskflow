import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/app_config.dart';

/// Centro por defecto del mapa cuando no hay ubicaciones (La Paz, Bolivia).
const defaultMapCenter = LatLng(-16.4955, -68.1336);

/// Capa con las teselas (imágenes del mapa) de OpenStreetMap.
TileLayer osmTileLayer() {
  return TileLayer(
    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    // La política de uso de OSM pide identificar la app.
    userAgentPackageName: AppConfig.osmUserAgentPackageName,
    maxNativeZoom: 19,
  );
}

/// Atribución obligatoria de OpenStreetMap. Siempre visible en el mapa;
/// al tocarla abre la página de derechos de autor de OSM.
Widget osmAttribution() {
  return SafeArea(
    child: SimpleAttributionLayer.singleLink(
      alignment: Alignment.bottomLeft,
      text: '© OpenStreetMap contributors',
      onTap: () => launchUrl(
        Uri.parse('https://www.openstreetmap.org/copyright'),
        mode: LaunchMode.externalApplication,
      ),
    ),
  );
}

/// Pin con el color de la prioridad de la tarea.
class TaskPin extends StatelessWidget {
  final Color color;
  final double size;

  const TaskPin({super.key, required this.color, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.location_on,
      color: color,
      size: size,
      shadows: const [Shadow(blurRadius: 4, color: Colors.black38)],
    );
  }
}

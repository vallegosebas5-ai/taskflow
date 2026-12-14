import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Error al obtener la ubicación, con un mensaje listo para mostrar.
class LocationException implements Exception {
  final String message;

  const LocationException(this.message);

  @override
  String toString() => message;
}

/// Obtiene la ubicación actual del dispositivo pidiendo permiso si hace falta.
class LocationService {
  Future<LatLng> getCurrentLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException(
        'La ubicación del teléfono está apagada. Actívala e intenta de nuevo.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationException('Se necesita permiso de ubicación.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(
        'El permiso de ubicación está bloqueado. Actívalo en los ajustes '
        'de la app.',
      );
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LatLng(position.latitude, position.longitude);
    } catch (_) {
      throw const LocationException('No se pudo obtener tu ubicación.');
    }
  }
}

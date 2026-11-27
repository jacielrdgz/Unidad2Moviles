import 'dart:async';

import 'package:geolocator/geolocator.dart';

import 'api_exceptions.dart';

/// Obtiene la ubicación del dispositivo (en web usa la geolocalización
/// del navegador, que pide permiso al usuario).
class UbicacionService {
  Future<Position> obtenerUbicacion() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const UbicacionException('El servicio de ubicación está apagado.');
    }

    var permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
    }
    if (permiso == LocationPermission.denied ||
        permiso == LocationPermission.deniedForever) {
      throw const UbicacionException('Permiso de ubicación denegado.');
    }

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low, // basta para el clima y es más rápido
          timeLimit: Duration(seconds: 10),
        ),
      );
    } on TimeoutException {
      throw const UbicacionException(
        'No se pudo obtener la ubicación a tiempo.',
      );
    }
  }
}

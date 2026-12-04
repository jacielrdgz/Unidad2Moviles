import 'dart:convert';

import 'package:flutter/services.dart';

/// Configuración global de la app.
class Config {
  /// API key de OpenWeatherMap. NO está en el código: se toma de
  /// `--dart-define=OWM_API_KEY=...` o, si no se pasó, del archivo
  /// `secrets/api_keys.json` (ignorado por git) con [cargarApiKey].
  static String apiKey = const String.fromEnvironment('OWM_API_KEY');

  /// Lee la key del archivo local para que funcione sin importar cómo se
  /// lance la app (F5, botón Run o `flutter run` sin opciones).
  static Future<void> cargarApiKey() async {
    if (apiKey.isNotEmpty) return;
    try {
      final json = jsonDecode(
        await rootBundle.loadString('secrets/api_keys.json'),
      );
      apiKey = (json['OWM_API_KEY'] as String? ?? '').trim();
    } catch (_) {
      // Sin archivo o con formato inválido: queda vacía y la app muestra
      // el diálogo "Problema con la API key" explicando qué hacer.
    }
  }

  static const baseUrl = String.fromEnvironment(
    'OWM_BASE_URL',
    defaultValue: 'https://api.openweathermap.org',
  );

  /// Búsqueda de ciudades por texto parcial (Open-Meteo, sin API key).
  static const geocodingUrl = String.fromEnvironment(
    'GEOCODING_URL',
    defaultValue: 'https://geocoding-api.open-meteo.com/v1/search',
  );

  /// Tiempo máximo de espera por petición antes de lanzar TimeoutException.
  static const timeout = Duration(seconds: 10);

  /// Ciudad que se muestra si el usuario niega el permiso de ubicación.
  static const ciudadPorDefecto = 'Ciudad de México';
  static const latPorDefecto = 19.4326;
  static const lonPorDefecto = -99.1332;
}

/// Configuración global de la app.
///
/// La API key NO se guarda en el código: se pasa al ejecutar con
/// `flutter run -d chrome --dart-define=OWM_API_KEY=tu_key`.
class Config {
  static const apiKey = String.fromEnvironment('OWM_API_KEY');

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

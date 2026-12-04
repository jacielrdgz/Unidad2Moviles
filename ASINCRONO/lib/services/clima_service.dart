import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/ciudad.dart';
import '../models/clima_actual.dart';
import '../models/pronostico.dart';
import 'api_exceptions.dart';

/// Clima actual + pronóstico de una misma ubicación.
class DatosClima {
  final ClimaActual actual;
  final Pronostico pronostico;

  /// Nombre a mostrar cuando el usuario eligió una ciudad en la búsqueda.
  final String? lugar;

  /// Momento en que la app recibió los datos. Puede ser más reciente que
  /// la medición (`actual.fecha`): OpenWeatherMap la renueva cada ~10 min.
  final DateTime consultado;

  DatosClima(this.actual, this.pronostico, {this.lugar, DateTime? consultado})
    : consultado = consultado ?? DateTime.now();
}

/// Cliente de la API REST de OpenWeatherMap.
///
/// Todas las peticiones son asíncronas (async/await), tienen timeout y
/// convierten cualquier fallo de red o HTTP en una [ApiException].
class ClimaService {
  final http.Client _client;
  final String apiKey;

  ClimaService({http.Client? client, String? apiKey})
    : _client = client ?? http.Client(),
      apiKey = apiKey ?? Config.apiKey;

  /// Pide clima actual y pronóstico en paralelo.
  Future<DatosClima> obtenerClima(double lat, double lon) async {
    if (apiKey.isEmpty) throw const ApiKeyInvalidaException();
    final params = {'lat': '$lat', 'lon': '$lon'};
    // Future.wait relanza el primer error tal cual (una ApiException).
    final r = await Future.wait<Object>([
      _get(_owm('/data/2.5/weather', params), _parseClimaActual),
      _get(_owm('/data/2.5/forecast', params), _parsePronostico),
    ]);
    return DatosClima(r[0] as ClimaActual, r[1] as Pronostico);
  }

  /// Busca ciudades por texto parcial ("Monte" -> Monterrey, Montevideo...)
  /// con la API pública de geocoding de Open-Meteo (no requiere key). La de
  /// OpenWeatherMap solo encuentra nombres exactos y no sirve para sugerir.
  Future<List<Ciudad>> buscarCiudades(String nombre) => _get(
    Uri.parse(Config.geocodingUrl).replace(
      queryParameters: {'name': nombre, 'count': '8', 'language': 'es'},
    ),
    _parseCiudades,
  );

  Uri _owm(String ruta, Map<String, String> params) =>
      Uri.parse('${Config.baseUrl}$ruta').replace(
        queryParameters: {
          ...params,
          'appid': apiKey,
          'units': 'metric',
          'lang': 'es',
        },
      );

  /// Hace el GET, valida el código HTTP y parsea el JSON en segundo plano
  /// con [compute] (en móvil corre en otro isolate; en web, en el mismo hilo).
  Future<T> _get<T>(Uri uri, T Function(String) parser) async {
    final http.Response respuesta;
    try {
      respuesta = await _client.get(uri).timeout(Config.timeout);
    } on TimeoutException {
      throw const TiempoAgotadoException();
    } on http.ClientException {
      // En web y móvil la falta de red llega como ClientException.
      throw const SinConexionException();
    }

    switch (respuesta.statusCode) {
      case 200:
        break;
      case 401:
        throw const ApiKeyInvalidaException();
      case 404:
        throw const NoEncontradoException();
      default: // 500, 502, 503, 429...
        throw ServidorException(respuesta.statusCode);
    }

    try {
      // utf8 explícito: acentos correctos aunque falte el charset en la cabecera.
      return await compute(parser, utf8.decode(respuesta.bodyBytes));
    } catch (_) {
      throw const RespuestaInvalidaException();
    }
  }
}

// Funciones de nivel superior: compute() solo acepta funciones top-level.
ClimaActual _parseClimaActual(String body) =>
    ClimaActual.fromJson(jsonDecode(body) as Map<String, dynamic>);

Pronostico _parsePronostico(String body) =>
    Pronostico.fromJson(jsonDecode(body) as Map<String, dynamic>);

// Sin coincidencias, Open-Meteo responde sin la clave "results".
List<Ciudad> _parseCiudades(String body) =>
    ((jsonDecode(body) as Map<String, dynamic>)['results'] as List? ?? const [])
        .map((e) => Ciudad.fromJson(e as Map<String, dynamic>))
        .toList();

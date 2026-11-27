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
  const DatosClima(this.actual, this.pronostico);
}

/// Cliente de la API REST de OpenWeatherMap.
///
/// Todas las peticiones son asíncronas (async/await), tienen timeout y
/// convierten cualquier fallo de red o HTTP en una [ApiException].
class ClimaService {
  final http.Client _client;
  final String _apiKey;

  ClimaService({http.Client? client, String apiKey = Config.apiKey})
    : _client = client ?? http.Client(),
      _apiKey = apiKey;

  /// Pide clima actual y pronóstico en paralelo.
  Future<DatosClima> obtenerClima(double lat, double lon) async {
    final params = {'lat': '$lat', 'lon': '$lon'};
    // Future.wait relanza el primer error tal cual (una ApiException).
    final r = await Future.wait<Object>([
      _get('/data/2.5/weather', params, _parseClimaActual),
      _get('/data/2.5/forecast', params, _parsePronostico),
    ]);
    return DatosClima(r[0] as ClimaActual, r[1] as Pronostico);
  }

  Future<List<Ciudad>> buscarCiudades(String nombre) =>
      _get('/geo/1.0/direct', {'q': nombre, 'limit': '5'}, _parseCiudades);

  /// Hace el GET, valida el código HTTP y parsea el JSON en segundo plano
  /// con [compute] (en móvil corre en otro isolate; en web, en el mismo hilo).
  Future<T> _get<T>(
    String ruta,
    Map<String, String> params,
    T Function(String) parser,
  ) async {
    if (_apiKey.isEmpty) throw const ApiKeyInvalidaException();

    final uri = Uri.parse('${Config.baseUrl}$ruta').replace(
      queryParameters: {
        ...params,
        'appid': _apiKey,
        'units': 'metric',
        'lang': 'es',
      },
    );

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

List<Ciudad> _parseCiudades(String body) => (jsonDecode(body) as List)
    .map((e) => Ciudad.fromJson(e as Map<String, dynamic>))
    .toList();

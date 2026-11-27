import 'dart:async';
import 'dart:convert';

import 'package:clima_asincrono/models/clima_actual.dart';
import 'package:clima_asincrono/services/api_exceptions.dart';
import 'package:clima_asincrono/services/clima_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// Respuestas reales recortadas de OpenWeatherMap.
const _weather = {
  'weather': [
    {'id': 500, 'description': 'lluvia ligera', 'icon': '10n'},
  ],
  'main': {
    'temp': 18.4,
    'feels_like': 18,
    'temp_min': 17.1,
    'temp_max': 19.9,
    'pressure': 1021,
    'humidity': 72,
  },
  'wind': {'speed': 3.6},
  'dt': 1700000000,
  'sys': {'country': 'MX', 'sunrise': 1699966800, 'sunset': 1700007600},
  'timezone': -21600,
  'name': 'Guadalajara',
};

const _forecast = {
  'list': [
    {
      'dt': 1700010800,
      'main': {'temp': 16},
      'weather': [
        {'id': 800, 'description': 'cielo claro'},
      ],
      'pop': 0.2,
    },
    {
      'dt': 1700021600,
      'main': {'temp': 14.5},
      'weather': [
        {'id': 801, 'description': 'algo de nubes'},
      ],
    },
  ],
  'city': {'timezone': -21600},
};

// Open-Meteo Geocoding: "results" desaparece cuando no hay coincidencias.
const _geo = {
  'results': [
    {
      'name': 'Monterrey',
      'latitude': 25.68435,
      'longitude': -100.31721,
      'country_code': 'MX',
      'country': 'México',
      'admin1': 'Estado de Nuevo León',
    },
  ],
};

ClimaService _servicio(MockClientHandler handler) =>
    ClimaService(client: MockClient(handler), apiKey: 'test');

void main() {
  group('Parsing de modelos', () {
    test('ClimaActual convierte números y hora local', () {
      final c = ClimaActual.fromJson(_weather);
      expect(c.ciudad, 'Guadalajara');
      expect(c.sensacion, 18.0); // llega como int y se vuelve double
      expect(c.humedad, 72);
      expect(c.condicionId, 500);
      expect(c.esDeNoche, isTrue);
      // 1700000000 UTC = 22:13 del 14-nov; con -6 h son las 16:13.
      expect(c.fecha.hour, 16);
      expect(c.zonaSegundos, -21600);
      // La hora de consulta se muestra en la zona de la ciudad.
      expect(
        aHoraLocal(DateTime.utc(2023, 11, 14, 22, 30), c.zonaSegundos).hour,
        16,
      );
    });
  });

  group('ClimaService', () {
    test('obtenerClima trae clima actual y pronóstico', () async {
      final s = _servicio((req) async {
        expect(req.url.queryParameters['units'], 'metric');
        expect(req.url.queryParameters['lang'], 'es');
        final body = req.url.path.endsWith('weather') ? _weather : _forecast;
        return http.Response(jsonEncode(body), 200);
      });

      final datos = await s.obtenerClima(20.6, -103.3);
      expect(datos.actual.ciudad, 'Guadalajara');
      expect(datos.pronostico.puntos, hasLength(2));
      expect(datos.pronostico.puntos[1].probLluvia, 0.0); // sin "pop"
    });

    test('buscarCiudades parsea la lista', () async {
      final s = _servicio(
        (_) async => http.Response(
          jsonEncode(_geo),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      );
      final ciudades = await s.buscarCiudades('Monterrey');
      expect(ciudades.single.region, 'Estado de Nuevo León, México');
      expect(ciudades.single.lat, 25.68435);
    });

    test('buscarCiudades sin coincidencias devuelve lista vacía', () async {
      final s = _servicio(
        (_) async => http.Response('{"generationtime_ms":0.05}', 200),
      );
      expect(await s.buscarCiudades('zzzzqq'), isEmpty);
    });

    final casos = <String, (MockClientHandler, Type)>{
      '401': ((_) async => http.Response('', 401), ApiKeyInvalidaException),
      '404': ((_) async => http.Response('', 404), NoEncontradoException),
      '500': ((_) async => http.Response('', 500), ServidorException),
      'sin red': (
        (_) async => throw http.ClientException('Failed to fetch'),
        SinConexionException,
      ),
      'timeout': (
        (_) async => throw TimeoutException('lento'),
        TiempoAgotadoException,
      ),
      'JSON roto': (
        (_) async => http.Response('no es json', 200),
        RespuestaInvalidaException,
      ),
    };

    casos.forEach((nombre, caso) {
      test('error $nombre se convierte en ${caso.$2}', () async {
        final s = _servicio(caso.$1);
        await expectLater(
          s.buscarCiudades('x'),
          throwsA(
            isA<ApiException>().having((e) => e.runtimeType, 'tipo', caso.$2),
          ),
        );
      });
    });

    test('sin API key no hace la petición', () async {
      final s = ClimaService(
        client: MockClient((_) async => fail('no debió llamar a la API')),
        apiKey: '',
      );
      await expectLater(
        s.obtenerClima(0, 0),
        throwsA(isA<ApiKeyInvalidaException>()),
      );
    });
  });
}

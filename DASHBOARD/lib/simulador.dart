import 'dart:math';

import 'modelos.dart';

/// ESP32 virtual: genera una lectura cada [cada] con el mismo formato JSON
/// que el firmware manda a Supabase, y emite la ventana de las últimas
/// [ventana] lecturas para que el StreamBuilder dibuje las gráficas.
class Esp32Virtual {
  Esp32Virtual({Random? rnd}) : _rnd = rnd ?? Random();

  final Random _rnd;

  /// Simula un incendio: la temperatura pasa el umbral y el MQ-2 detecta humo.
  bool calor = false;

  double _temp = 24, _hum = 55, _aire = 900;
  int _id = 0;

  Map<String, dynamic> _fila(DateTime ahora) {
    final objetivo = calor ? 34.0 : 24.0;
    _temp += (objetivo - _temp) * 0.15 + (_rnd.nextDouble() - 0.5) * 0.6;
    _hum = (_hum + (_rnd.nextDouble() - 0.5) * 2 - (calor ? 0.4 : 0))
        .clamp(20, 95);
    final aireObjetivo = calor ? 2800.0 : 900.0;
    _aire = (_aire + (aireObjetivo - _aire) * 0.12 + (_rnd.nextDouble() - 0.5) * 120)
        .clamp(300, 3500);
    return {
      'id': ++_id,
      'temperature': double.parse(_temp.toStringAsFixed(1)),
      'humidity': double.parse(_hum.toStringAsFixed(1)),
      'air_quality': _aire.round(),
      'local_alarm_status': _temp > umbralTemp,
      'rssi': -55 - _rnd.nextInt(25),
      'created_at': ahora.toIso8601String(),
    };
  }

  Stream<List<Telemetria>> lecturas({
    Duration cada = const Duration(seconds: 2),
    int ventana = 30,
  }) async* {
    final lista = <Telemetria>[];
    while (true) {
      lista.add(Telemetria.fromMap(_fila(DateTime.now())));
      if (lista.length > ventana) lista.removeAt(0);
      yield List.unmodifiable(lista);
      await Future.delayed(cada);
    }
  }
}

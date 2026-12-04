import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:dashboard_iot/modelos.dart';
import 'package:dashboard_iot/simulador.dart';

void main() {
  test('ESP32 virtual: ventana limitada, rangos válidos y alarma con calor', () async {
    final esp = Esp32Virtual(rnd: Random(1));
    final flujo = esp.lecturas(cada: Duration.zero, ventana: 5);

    final normales = await flujo.take(8).last;
    expect(normales.length, 5);
    expect(normales.map((t) => t.id), [4, 5, 6, 7, 8]);
    for (final t in normales) {
      expect(t.humidity, inInclusiveRange(20, 95));
      expect(t.airQuality, inInclusiveRange(300, 3500));
      expect(t.critica, isFalse);
    }

    esp.calor = true;
    final calientes = await esp.lecturas(cada: Duration.zero).take(40).last;
    expect(calientes.last.critica, isTrue);
    expect(calientes.last.localAlarm, isTrue);
    expect(calientes.last.temperature, greaterThan(umbralTemp));
  });
}

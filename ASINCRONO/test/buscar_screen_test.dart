import 'dart:convert';

import 'package:clima_asincrono/models/ciudad.dart';
import 'package:clima_asincrono/screens/buscar_screen.dart';
import 'package:clima_asincrono/services/clima_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  // Los tests corren con asserts activos (como `flutter run` en debug), así
  // que detectan errores como un setState que devuelve un Future.
  testWidgets('escribir muestra sugerencias y tocar una la devuelve', (
    tester,
  ) async {
    final servicio = ClimaService(
      apiKey: 'test',
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'results': [
              {
                'name': 'Monterrey',
                'latitude': 25.68,
                'longitude': -100.31,
                'country': 'México',
                'admin1': 'Nuevo León',
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    );

    Ciudad? elegida;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              elegida = await Navigator.push<Ciudad>(
                context,
                MaterialPageRoute(
                  builder: (_) => BuscarScreen(servicio: servicio),
                ),
              );
            },
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Monte');
    await tester.pump(const Duration(milliseconds: 500)); // espera del debounce
    await _esperarRed(tester);
    expect(find.text('Nuevo León, México'), findsOneWidget);

    // Enter también busca (aquí fallaba el setState en modo debug).
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await _esperarRed(tester);

    await tester.tap(find.text('Monterrey'));
    await tester.pumpAndSettle();
    expect(elegida?.nombre, 'Monterrey');
    expect(tester.takeException(), isNull);
  });
}

/// compute() y el cliente HTTP usan tiempo real, que el reloj falso de
/// testWidgets no avanza: se deja correr un momento con runAsync.
Future<void> _esperarRed(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 300)),
  );
  await tester.pumpAndSettle();
}

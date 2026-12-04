import 'dart:ui';

import 'package:flutter/material.dart';

import 'config.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Config.cargarApiKey();
  runApp(const ClimaApp());
}

class ClimaApp extends StatelessWidget {
  const ClimaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Clima Asíncrono',
      debugShowCheckedModeBanner: false,
      // En web Flutter solo arrastra con el dedo; esto habilita arrastrar
      // con mouse y trackpad (listas horizontales, deslizar para recargar).
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: PointerDeviceKind.values.toSet(),
      ),
      theme: ThemeData(colorSchemeSeed: Colors.blue, useMaterial3: true),
      home: const HomeScreen(),
    );
  }
}

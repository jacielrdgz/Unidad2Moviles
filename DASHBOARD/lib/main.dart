import 'package:flutter/material.dart';

import 'dashboard.dart';

void main() => runApp(const AppDashboard());

class AppDashboard extends StatelessWidget {
  const AppDashboard({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Dashboard IoT',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
        home: const PaginaDashboard(),
      );
}

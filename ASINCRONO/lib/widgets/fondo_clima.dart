import 'package:flutter/material.dart';

/// Grupos de condición de OpenWeatherMap según el código `weather.id`.
/// https://openweathermap.org/weather-conditions
enum GrupoClima { tormenta, llovizna, lluvia, nieve, niebla, despejado, nubes }

GrupoClima grupoDe(int id) => switch (id) {
  < 300 => GrupoClima.tormenta,
  < 400 => GrupoClima.llovizna,
  < 600 => GrupoClima.lluvia,
  < 700 => GrupoClima.nieve,
  < 800 => GrupoClima.niebla,
  800 => GrupoClima.despejado,
  _ => GrupoClima.nubes,
};

IconData iconoClima(int id, {bool noche = false}) => switch (grupoDe(id)) {
  GrupoClima.tormenta => Icons.thunderstorm,
  GrupoClima.llovizna => Icons.grain,
  GrupoClima.lluvia => Icons.water_drop,
  GrupoClima.nieve => Icons.ac_unit,
  GrupoClima.niebla => Icons.foggy,
  GrupoClima.despejado => noche ? Icons.nightlight_round : Icons.wb_sunny,
  GrupoClima.nubes => noche ? Icons.nights_stay : Icons.cloud,
};

List<Color> _degradado(int? id, bool noche) {
  if (id == null) return const [Color(0xFF2F80ED), Color(0xFF56CCF2)];
  if (noche) return const [Color(0xFF0F2027), Color(0xFF2C5364)];
  return switch (grupoDe(id)) {
    GrupoClima.despejado => const [Color(0xFF2F80ED), Color(0xFF56CCF2)],
    GrupoClima.nubes => const [Color(0xFF4B5D6E), Color(0xFF8E9EAB)],
    GrupoClima.llovizna ||
    GrupoClima.lluvia => const [Color(0xFF182848), Color(0xFF4B6CB7)],
    GrupoClima.tormenta => const [Color(0xFF141E30), Color(0xFF414345)],
    GrupoClima.nieve => const [Color(0xFF3A6073), Color(0xFF83A4D4)],
    GrupoClima.niebla => const [Color(0xFF3F4C6B), Color(0xFF606C88)],
  };
}

/// Fondo con degradado que cambia (animado) según el clima y la hora.
/// También pone texto, iconos e indicadores en blanco para el contenido.
class FondoClima extends StatelessWidget {
  final int? condicionId;
  final bool noche;
  final Widget child;

  const FondoClima({
    super.key,
    required this.condicionId,
    required this.noche,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 800),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _degradado(condicionId, noche),
        ),
      ),
      child: Theme(
        data: tema.copyWith(
          textTheme: tema.textTheme.apply(
            bodyColor: Colors.white,
            displayColor: Colors.white,
          ),
          iconTheme: const IconThemeData(color: Colors.white),
          progressIndicatorTheme: const ProgressIndicatorThemeData(
            color: Colors.white,
          ),
        ),
        child: child,
      ),
    );
  }
}

/// Tarjeta semitransparente sobre el degradado.
class TarjetaVidrio extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const TarjetaVidrio({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
    ),
    child: child,
  );
}

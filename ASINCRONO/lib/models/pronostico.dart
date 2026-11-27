import 'clima_actual.dart';

/// Un punto del pronóstico cada 3 horas.
class PuntoPronostico {
  final DateTime fecha; // hora local de la ciudad
  final double temperatura;
  final int condicionId;
  final String descripcion;
  final double probLluvia; // 0.0 a 1.0

  const PuntoPronostico({
    required this.fecha,
    required this.temperatura,
    required this.condicionId,
    required this.descripcion,
    required this.probLluvia,
  });

  factory PuntoPronostico.fromJson(Map<String, dynamic> json, int zona) {
    final weather = (json['weather'] as List).first as Map<String, dynamic>;
    return PuntoPronostico(
      fecha: horaLocal(json['dt'] as num, zona),
      temperatura: ((json['main'] as Map<String, dynamic>)['temp'] as num)
          .toDouble(),
      condicionId: (weather['id'] as num).toInt(),
      descripcion: weather['description'] as String? ?? '',
      probLluvia: (json['pop'] as num? ?? 0).toDouble(),
    );
  }
}

/// Pronóstico de 5 días cada 3 horas (endpoint `/data/2.5/forecast`).
class Pronostico {
  final List<PuntoPronostico> puntos;

  const Pronostico(this.puntos);

  factory Pronostico.fromJson(Map<String, dynamic> json) {
    final zona =
        ((json['city'] as Map<String, dynamic>?)?['timezone'] as num?)
            ?.toInt() ??
        0;
    return Pronostico(
      (json['list'] as List)
          .map((e) => PuntoPronostico.fromJson(e as Map<String, dynamic>, zona))
          .toList(),
    );
  }
}

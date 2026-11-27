/// Clima actual de una ciudad (endpoint `/data/2.5/weather`).
class ClimaActual {
  final String ciudad;
  final String pais;
  final double temperatura;
  final double sensacion;
  final double minima;
  final double maxima;
  final int humedad;
  final int presion;
  final double viento; // m/s
  final String descripcion;
  final String icono; // código de OpenWeatherMap, p. ej. "01d"
  // Grupo de clima: 2xx tormenta, 5xx lluvia, 800 despejado...
  final int condicionId;
  final DateTime fecha; // hora local de la ciudad
  final DateTime amanecer;
  final DateTime atardecer;
  final int zonaSegundos; // desfase de la ciudad respecto a UTC

  const ClimaActual({
    required this.ciudad,
    required this.pais,
    required this.temperatura,
    required this.sensacion,
    required this.minima,
    required this.maxima,
    required this.humedad,
    required this.presion,
    required this.viento,
    required this.descripcion,
    required this.icono,
    required this.condicionId,
    required this.fecha,
    required this.amanecer,
    required this.atardecer,
    required this.zonaSegundos,
  });

  /// El icono de OpenWeatherMap termina en "n" cuando es de noche.
  bool get esDeNoche => icono.endsWith('n');

  factory ClimaActual.fromJson(Map<String, dynamic> json) {
    final main = json['main'] as Map<String, dynamic>;
    final weather = (json['weather'] as List).first as Map<String, dynamic>;
    final sys = json['sys'] as Map<String, dynamic>;
    final zona = (json['timezone'] as num?)?.toInt() ?? 0;

    return ClimaActual(
      ciudad: json['name'] as String? ?? '',
      pais: sys['country'] as String? ?? '',
      temperatura: (main['temp'] as num).toDouble(),
      sensacion: (main['feels_like'] as num).toDouble(),
      minima: (main['temp_min'] as num).toDouble(),
      maxima: (main['temp_max'] as num).toDouble(),
      humedad: (main['humidity'] as num).toInt(),
      presion: (main['pressure'] as num).toInt(),
      viento: ((json['wind'] as Map<String, dynamic>?)?['speed'] as num? ?? 0)
          .toDouble(),
      descripcion: weather['description'] as String? ?? '',
      icono: weather['icon'] as String? ?? '01d',
      condicionId: (weather['id'] as num).toInt(),
      fecha: horaLocal(json['dt'] as num, zona),
      amanecer: horaLocal(sys['sunrise'] as num, zona),
      atardecer: horaLocal(sys['sunset'] as num, zona),
      zonaSegundos: zona,
    );
  }
}

/// Convierte un instante cualquiera a la hora local de la ciudad.
DateTime aHoraLocal(DateTime instante, int zonaSegundos) =>
    instante.toUtc().add(Duration(seconds: zonaSegundos));

/// Convierte un timestamp Unix (segundos) a la hora local de la ciudad.
/// Se guarda como UTC desplazado para que no influya la zona del navegador.
DateTime horaLocal(num unix, int zonaSegundos) =>
    DateTime.fromMillisecondsSinceEpoch(
      (unix.toInt() + zonaSegundos) * 1000,
      isUtc: true,
    );

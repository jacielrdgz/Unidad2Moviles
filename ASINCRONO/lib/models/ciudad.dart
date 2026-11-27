/// Resultado de la búsqueda de ciudades (endpoint `/geo/1.0/direct`).
class Ciudad {
  final String nombre;
  final String? estado;
  final String pais;
  final double lat;
  final double lon;

  const Ciudad({
    required this.nombre,
    this.estado,
    required this.pais,
    required this.lat,
    required this.lon,
  });

  /// Texto secundario: "Jalisco, MX".
  String get region => [if (estado != null) estado!, pais].join(', ');

  factory Ciudad.fromJson(Map<String, dynamic> json) {
    final nombresLocales = json['local_names'] as Map<String, dynamic>?;
    return Ciudad(
      // Prefiere el nombre en español si la API lo trae.
      nombre: nombresLocales?['es'] as String? ?? json['name'] as String,
      estado: json['state'] as String?,
      pais: json['country'] as String? ?? '',
      lat: (json['lat'] as num).toDouble(),
      lon: (json['lon'] as num).toDouble(),
    );
  }
}

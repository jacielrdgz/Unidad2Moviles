/// Resultado de la búsqueda de ciudades (Open-Meteo Geocoding API).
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

  /// Texto secundario: "Jalisco, México".
  String get region => [?estado, pais].join(', ');

  factory Ciudad.fromJson(Map<String, dynamic> json) {
    return Ciudad(
      nombre: json['name'] as String,
      estado: json['admin1'] as String?,
      pais: json['country'] as String? ?? json['country_code'] as String? ?? '',
      lat: (json['latitude'] as num).toDouble(),
      lon: (json['longitude'] as num).toDouble(),
    );
  }
}

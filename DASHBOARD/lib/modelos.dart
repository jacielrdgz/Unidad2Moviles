// Misma estructura que la tabla `telemetria` de Supabase del proyecto
// INTEGRADOR (estación climática ESP32), para que este dashboard sea su
// módulo visual base.

const double umbralTemp = 30.0; // igual que el trigger de alarmas en Supabase

class Telemetria {
  final int id;
  final double temperature;
  final double humidity;
  final int? airQuality; // lectura analógica del MQ-2 (0-4095)
  final bool localAlarm;
  final int? rssi; // señal Wi-Fi en dBm
  final DateTime createdAt;

  const Telemetria({
    required this.id,
    required this.temperature,
    required this.humidity,
    this.airQuality,
    required this.localAlarm,
    this.rssi,
    required this.createdAt,
  });

  factory Telemetria.fromMap(Map<String, dynamic> m) => Telemetria(
        id: m['id'] as int,
        temperature: (m['temperature'] as num).toDouble(),
        humidity: (m['humidity'] as num).toDouble(),
        airQuality: (m['air_quality'] as num?)?.toInt(),
        localAlarm: m['local_alarm_status'] as bool? ?? false,
        rssi: (m['rssi'] as num?)?.toInt(),
        createdAt: DateTime.parse(m['created_at'] as String),
      );

  bool get critica => temperature > umbralTemp;
}

const _dias = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

/// "Lun", "Mar"... sin depender del paquete intl.
String diaCorto(DateTime d) => _dias[d.weekday - 1];

/// "07:05"
String hora(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// "lluvia ligera" -> "Lluvia ligera"
String capitalizar(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

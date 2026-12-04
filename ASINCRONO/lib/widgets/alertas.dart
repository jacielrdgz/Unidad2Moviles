import 'package:flutter/material.dart';

import '../services/api_exceptions.dart';

String mensajeDe(Object error) =>
    error is ApiException ? error.mensaje : 'Error inesperado: $error';

IconData iconoDe(Object error) => switch (error) {
  SinConexionException() => Icons.wifi_off,
  TiempoAgotadoException() => Icons.timer_off,
  ApiKeyInvalidaException() => Icons.key_off,
  NoEncontradoException() => Icons.search_off,
  ServidorException() => Icons.cloud_off,
  UbicacionException() => Icons.location_off,
  _ => Icons.error_outline,
};

/// Notifica un error al usuario: diálogo si es de configuración (API key),
/// SnackBar con botón "Reintentar" para los errores de red.
void mostrarError(
  BuildContext context,
  Object error, {
  VoidCallback? onReintentar,
}) {
  if (error is ApiKeyInvalidaException) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.key_off),
        title: const Text('Problema con la API key'),
        content: Text(
          '${error.mensaje}\n\n'
          'Copia secrets/api_keys.example.json como secrets/api_keys.json, '
          'pega tu key y vuelve a ejecutar la app.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
    return;
  }
  mostrarAviso(
    context,
    mensajeDe(error),
    icono: iconoDe(error),
    onReintentar: onReintentar,
  );
}

void mostrarAviso(
  BuildContext context,
  String mensaje, {
  IconData icono = Icons.info_outline,
  VoidCallback? onReintentar,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Row(
          children: [
            Icon(icono, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(mensaje)),
          ],
        ),
        action: onReintentar == null
            ? null
            : SnackBarAction(label: 'Reintentar', onPressed: onReintentar),
      ),
    );
}

/// Pantalla de error dentro del FutureBuilder, con botón para reintentar.
class VistaError extends StatelessWidget {
  final Object error;
  final VoidCallback onReintentar;

  const VistaError({
    super.key,
    required this.error,
    required this.onReintentar,
  });

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(iconoDe(error), size: 72),
            const SizedBox(height: 16),
            Text('Algo salió mal', style: texto.headlineSmall),
            const SizedBox(height: 8),
            Text(
              mensajeDe(error),
              textAlign: TextAlign.center,
              style: texto.bodyLarge,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onReintentar,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

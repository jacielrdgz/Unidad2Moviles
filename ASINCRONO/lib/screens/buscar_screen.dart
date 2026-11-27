import 'package:flutter/material.dart';

import '../models/ciudad.dart';
import '../services/clima_service.dart';
import '../widgets/alertas.dart';
import '../widgets/cargando.dart';

/// Busca ciudades con la API de Geocoding y devuelve la elegida con
/// `Navigator.pop`.
class BuscarScreen extends StatefulWidget {
  final ClimaService servicio;
  const BuscarScreen({super.key, required this.servicio});

  @override
  State<BuscarScreen> createState() => _BuscarScreenState();
}

class _BuscarScreenState extends State<BuscarScreen> {
  final _texto = TextEditingController();

  /// Null mientras no se ha buscado nada.
  Future<List<Ciudad>>? _futuro;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _buscar() {
    final consulta = _texto.text.trim();
    if (consulta.isEmpty) return;
    final futuro = widget.servicio.buscarCiudades(consulta);
    futuro.then(
      // Quita el aviso de un error anterior si ahora sí respondió.
      (_) {
        if (mounted) ScaffoldMessenger.of(context).hideCurrentSnackBar();
      },
      onError: (Object error) {
        if (mounted) mostrarError(context, error, onReintentar: _buscar);
      },
    );
    setState(() => _futuro = futuro);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _texto,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _buscar(),
          decoration: const InputDecoration(
            hintText: 'Buscar ciudad (ej. Monterrey)',
            border: InputBorder.none,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Buscar',
            icon: const Icon(Icons.search),
            onPressed: _buscar,
          ),
        ],
      ),
      body: _futuro == null
          ? const _Mensaje(
              icono: Icons.travel_explore,
              texto: 'Escribe el nombre de una ciudad y presiona Enter.',
            )
          : FutureBuilder<List<Ciudad>>(
              future: _futuro,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Cargando(mensaje: 'Buscando ciudades...');
                }
                if (snapshot.hasError) {
                  return VistaError(
                    error: snapshot.error!,
                    onReintentar: _buscar,
                  );
                }
                final ciudades = snapshot.data!;
                if (ciudades.isEmpty) {
                  return _Mensaje(
                    icono: Icons.search_off,
                    texto: 'No se encontraron ciudades para "${_texto.text}".',
                  );
                }
                return ListView.separated(
                  itemCount: ciudades.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final c = ciudades[i];
                    return ListTile(
                      leading: const Icon(Icons.location_city),
                      title: Text(c.nombre),
                      subtitle: Text(c.region),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.pop(context, c),
                    );
                  },
                );
              },
            ),
    );
  }
}

class _Mensaje extends StatelessWidget {
  final IconData icono;
  final String texto;
  const _Mensaje({required this.icono, required this.texto});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 64, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 16),
          Text(texto, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

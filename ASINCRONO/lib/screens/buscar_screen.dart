import 'dart:async';

import 'package:flutter/material.dart';

import '../models/ciudad.dart';
import '../services/clima_service.dart';
import '../widgets/alertas.dart';

/// Busca ciudades mientras el usuario escribe (Geocoding API) y muestra
/// las coincidencias en una lista desplegable. Devuelve la elegida con
/// `Navigator.pop`.
class BuscarScreen extends StatefulWidget {
  final ClimaService servicio;
  const BuscarScreen({super.key, required this.servicio});

  @override
  State<BuscarScreen> createState() => _BuscarScreenState();
}

class _BuscarScreenState extends State<BuscarScreen> {
  /// Espera tras la última tecla antes de consultar, para no hacer una
  /// petición por cada letra.
  static const _espera = Duration(milliseconds: 400);
  static const _minLetras = 2;

  final _texto = TextEditingController();
  Timer? _temporizador;

  /// Null mientras no hay texto suficiente para buscar.
  Future<List<Ciudad>>? _futuro;

  @override
  void dispose() {
    _temporizador?.cancel();
    _texto.dispose();
    super.dispose();
  }

  void _alEscribir(String texto) {
    _temporizador?.cancel();
    if (texto.trim().length < _minLetras) {
      setState(() {
        _futuro = null;
      });
      return;
    }
    _temporizador = Timer(_espera, _buscar);
  }

  void _buscar() {
    _temporizador?.cancel();
    final consulta = _texto.text.trim();
    if (consulta.length < _minLetras) return;

    final futuro = widget.servicio.buscarCiudades(consulta);
    futuro.then(
      (_) {
        if (mounted) ScaffoldMessenger.of(context).hideCurrentSnackBar();
      },
      onError: (Object error) {
        // Solo avisa si es la búsqueda más reciente (no una vieja que tardó).
        if (mounted && identical(futuro, _futuro)) {
          mostrarError(context, error, onReintentar: _buscar);
        }
      },
    );
    // Cuerpo con llaves: una flecha devolvería el Future y setState lo rechaza.
    setState(() {
      _futuro = futuro;
    });
  }

  void _limpiar() {
    _temporizador?.cancel();
    _texto.clear();
    setState(() {
      _futuro = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Buscar ciudad')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                ListenableBuilder(
                  listenable: _texto,
                  builder: (context, _) => TextField(
                    controller: _texto,
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    onChanged: _alEscribir,
                    onSubmitted: (_) => _buscar(),
                    decoration: InputDecoration(
                      hintText: 'Escribe una ciudad (ej. Monterrey)',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _texto.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Borrar',
                              icon: const Icon(Icons.close),
                              onPressed: _limpiar,
                            ),
                      border: const OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(28)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: _futuro == null
                      ? const _Mensaje(
                          icono: Icons.travel_explore,
                          texto:
                              'Escribe al menos 2 letras y aparecerán '
                              'las ciudades que coinciden.',
                        )
                      : _ListaDesplegable(
                          futuro: _futuro!,
                          consulta: _texto.text.trim(),
                          onReintentar: _buscar,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Resultados bajo el campo de texto, manejados con FutureBuilder.
class _ListaDesplegable extends StatelessWidget {
  final Future<List<Ciudad>> futuro;
  final String consulta;
  final VoidCallback onReintentar;

  const _ListaDesplegable({
    required this.futuro,
    required this.consulta,
    required this.onReintentar,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Ciudad>>(
      future: futuro,
      builder: (context, snapshot) {
        final cargando = snapshot.connectionState != ConnectionState.done;

        // Mientras llega la nueva búsqueda se siguen viendo los resultados
        // anteriores (FutureBuilder los conserva) con una barra de progreso.
        if (cargando && !snapshot.hasData) {
          return const Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          );
        }
        if (!cargando && snapshot.hasError) {
          return VistaError(error: snapshot.error!, onReintentar: onReintentar);
        }

        final ciudades = snapshot.data ?? const [];
        if (!cargando && ciudades.isEmpty) {
          return _Mensaje(
            icono: Icons.search_off,
            texto: 'No se encontraron ciudades para "$consulta".',
          );
        }

        return Align(
          alignment: Alignment.topCenter,
          child: Card(
            elevation: 4,
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (cargando) const LinearProgressIndicator(minHeight: 2),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: ciudades.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final c = ciudades[i];
                      return ListTile(
                        leading: const Icon(Icons.location_on_outlined),
                        title: Text(c.nombre),
                        subtitle: Text(c.region),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.pop(context, c),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Mensaje extends StatelessWidget {
  final IconData icono;
  final String texto;
  const _Mensaje({required this.icono, required this.texto});

  @override
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, -0.4),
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

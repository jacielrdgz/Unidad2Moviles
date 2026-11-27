import 'dart:math';

import 'package:flutter/material.dart';

import '../config.dart';
import '../models/ciudad.dart';
import '../models/clima_actual.dart';
import '../models/pronostico.dart';
import '../services/api_exceptions.dart';
import '../services/clima_service.dart';
import '../services/ubicacion_service.dart';
import '../utils/formato.dart';
import '../widgets/alertas.dart';
import '../widgets/cargando.dart';
import '../widgets/fondo_clima.dart';
import '../widgets/grafica_pronostico.dart';
import 'buscar_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _clima = ClimaService();
  final _ubicacion = UbicacionService();

  /// Future que escucha el FutureBuilder. Se crea fuera de build() para no
  /// repetir la petición en cada redibujado.
  late Future<DatosClima> _futuro;

  /// Cómo volver a pedir los datos (ubicación actual o ciudad buscada).
  late Future<DatosClima> Function() _fuente;

  /// Últimos datos buenos: mantienen el color del fondo durante una recarga.
  DatosClima? _ultimo;

  @override
  void initState() {
    super.initState();
    _cargar(_porUbicacion);
  }

  void _cargar(Future<DatosClima> Function() fuente) {
    _fuente = fuente;
    _futuro = fuente();
    _futuro.then(
      (datos) {
        if (mounted) setState(() => _ultimo = datos);
      },
      onError: (Object error) {
        if (mounted) mostrarError(context, error, onReintentar: _recargar);
      },
    );
  }

  void _recargar() => setState(() => _cargar(_fuente));

  /// Pide la ubicación; si falla usa la ciudad por defecto y lo avisa.
  Future<DatosClima> _porUbicacion() async {
    var lat = Config.latPorDefecto, lon = Config.lonPorDefecto;
    try {
      final posicion = await _ubicacion.obtenerUbicacion();
      lat = posicion.latitude;
      lon = posicion.longitude;
    } catch (e) {
      final motivo = e is UbicacionException
          ? e.mensaje
          : 'No se pudo obtener la ubicación.';
      if (mounted) {
        mostrarAviso(
          context,
          '$motivo Mostrando ${Config.ciudadPorDefecto}.',
          icono: Icons.location_off,
        );
      }
    }
    return _clima.obtenerClima(lat, lon);
  }

  Future<void> _abrirBusqueda() async {
    final ciudad = await Navigator.push<Ciudad>(
      context,
      MaterialPageRoute(builder: (_) => BuscarScreen(servicio: _clima)),
    );
    if (ciudad == null) return;
    setState(
      () => _cargar(() async {
        final d = await _clima.obtenerClima(ciudad.lat, ciudad.lon);
        // Muestra el nombre elegido, no el de la estación más cercana.
        return DatosClima(
          d.actual,
          d.pronostico,
          lugar: '${ciudad.nombre}, ${ciudad.pais}',
          consultado: d.consultado,
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: const Text('Clima Asíncrono'),
        actions: [
          IconButton(
            tooltip: 'Mi ubicación',
            icon: const Icon(Icons.my_location),
            onPressed: () => setState(() => _cargar(_porUbicacion)),
          ),
          IconButton(
            tooltip: 'Buscar ciudad',
            icon: const Icon(Icons.search),
            onPressed: _abrirBusqueda,
          ),
        ],
      ),
      body: FondoClima(
        condicionId: _ultimo?.actual.condicionId,
        noche: _ultimo?.actual.esDeNoche ?? false,
        child: SafeArea(
          child: FutureBuilder<DatosClima>(
            future: _futuro,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Cargando(mensaje: 'Consultando el clima...');
              }
              if (snapshot.hasError) {
                return VistaError(
                  error: snapshot.error!,
                  onReintentar: _recargar,
                );
              }
              return RefreshIndicator(
                onRefresh: () async {
                  _recargar();
                  // Espera la petición sin relanzar el error (ya se notifica).
                  await _futuro.then((_) {}, onError: (_) {});
                },
                child: _ContenidoClima(datos: snapshot.data!),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ContenidoClima extends StatelessWidget {
  final DatosClima datos;
  const _ContenidoClima({required this.datos});

  @override
  Widget build(BuildContext context) {
    final a = datos.actual;
    final texto = Theme.of(context).textTheme;

    // El ListView ocupa todo el ancho (la rueda del mouse funciona en
    // cualquier parte) y el contenido se centra a máximo 720 px.
    return LayoutBuilder(
      builder: (context, caja) => Scrollbar(
        child: ListView(
          physics:
              const AlwaysScrollableScrollPhysics(), // para RefreshIndicator
          padding: EdgeInsets.fromLTRB(
            max(20, (caja.maxWidth - 720) / 2),
            8,
            max(20, (caja.maxWidth - 720) / 2),
            32,
          ),
          children: [
            Text(
              datos.lugar ?? '${a.ciudad}, ${a.pais}',
              textAlign: TextAlign.center,
              style: texto.headlineMedium,
            ),
            Text(
              'Medición ${diaCorto(a.fecha)} ${hora(a.fecha)}  ·  consultado '
              '${hora(aHoraLocal(datos.consultado, a.zonaSegundos))} '
              '(hora de la ciudad)',
              textAlign: TextAlign.center,
              style: texto.bodyMedium?.copyWith(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            Icon(iconoClima(a.condicionId, noche: a.esDeNoche), size: 96),
            Text(
              '${a.temperatura.round()}°C',
              textAlign: TextAlign.center,
              style: texto.displayLarge?.copyWith(fontWeight: FontWeight.w300),
            ),
            Text(
              capitalizar(a.descripcion),
              textAlign: TextAlign.center,
              style: texto.titleLarge,
            ),
            Text(
              'Máx ${a.maxima.round()}°  ·  Mín ${a.minima.round()}°  ·  '
              'Sensación ${a.sensacion.round()}°',
              textAlign: TextAlign.center,
              style: texto.bodyLarge?.copyWith(color: Colors.white70),
            ),
            const SizedBox(height: 24),
            _Detalles(clima: a),
            const SizedBox(height: 16),
            _ProximasHoras(puntos: datos.pronostico.puntos.take(8).toList()),
            const SizedBox(height: 16),
            TarjetaVidrio(
              padding: const EdgeInsets.fromLTRB(8, 16, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 12, bottom: 12),
                    child: Text(
                      'Temperatura · próximos 5 días',
                      style: texto.titleMedium,
                    ),
                  ),
                  GraficaPronostico(puntos: datos.pronostico.puntos),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Detalles extends StatelessWidget {
  final ClimaActual clima;
  const _Detalles({required this.clima});

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.water_drop_outlined, 'Humedad', '${clima.humedad}%'),
      (Icons.air, 'Viento', '${(clima.viento * 3.6).round()} km/h'),
      (Icons.speed, 'Presión', '${clima.presion} hPa'),
      (Icons.wb_twilight, 'Amanecer', hora(clima.amanecer)),
      (Icons.nights_stay_outlined, 'Atardecer', hora(clima.atardecer)),
    ];
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      alignment: WrapAlignment.center,
      children: [
        for (final (icono, etiqueta, valor) in items)
          SizedBox(
            width: 96, // 3 por fila en un celular de 375 px
            child: TarjetaVidrio(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              child: Column(
                children: [
                  Icon(icono),
                  const SizedBox(height: 4),
                  Text(etiqueta, style: const TextStyle(color: Colors.white70)),
                  Text(
                    valor,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ProximasHoras extends StatefulWidget {
  final List<PuntoPronostico> puntos;
  const _ProximasHoras({required this.puntos});

  @override
  State<_ProximasHoras> createState() => _ProximasHorasState();
}

class _ProximasHorasState extends State<_ProximasHoras> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final puntos = widget.puntos;
    return TarjetaVidrio(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      // Barra visible para que se note que la lista se desliza de lado.
      child: Scrollbar(
        controller: _scroll,
        thumbVisibility: true,
        child: SizedBox(
          height: 122,
          child: ListView.separated(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            itemCount: puntos.length,
            separatorBuilder: (_, _) => const SizedBox(width: 20),
            itemBuilder: (context, i) {
              final p = puntos[i];
              final noche = p.fecha.hour < 6 || p.fecha.hour >= 19;
              return Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    hora(p.fecha),
                    style: const TextStyle(color: Colors.white70),
                  ),
                  Icon(iconoClima(p.condicionId, noche: noche)),
                  Text(
                    '${p.temperatura.round()}°',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '💧${(p.probLluvia * 100).round()}%',
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

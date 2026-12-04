import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import 'modelos.dart';
import 'simulador.dart';

const _colTemp = Color(0xFFE65100);
const _colHum = Color(0xFF1565C0);

class PaginaDashboard extends StatefulWidget {
  const PaginaDashboard({super.key, this.esp32});

  final Esp32Virtual? esp32;

  @override
  State<PaginaDashboard> createState() => _PaginaDashboardState();
}

class _PaginaDashboardState extends State<PaginaDashboard> {
  late final Esp32Virtual _esp32 = widget.esp32 ?? Esp32Virtual();
  // Se crea una sola vez: si se creara en build, cada setState reiniciaría el flujo.
  late final Stream<List<Telemetria>> _flujo = _esp32.lecturas();
  bool _verTemp = true, _verHum = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart-Environment IoT · Dashboard'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.tonalIcon(
              onPressed: () => setState(() => _esp32.calor = !_esp32.calor),
              icon: Icon(_esp32.calor ? Icons.ac_unit : Icons.local_fire_department),
              label: Text(_esp32.calor ? 'Normalizar' : 'Simular incendio'),
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<Telemetria>>(
        stream: _flujo,
        builder: (context, snap) {
          final datos = snap.data;
          if (datos == null || datos.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          final ultima = datos.last;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _estado(ultima),
              if (ultima.critica) _bannerAlarma(ultima),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  _Gauge(
                    titulo: 'Temperatura',
                    valor: ultima.temperature,
                    max: 50,
                    unidad: '°C',
                    color: ultima.critica ? Colors.red : _colTemp,
                  ),
                  _Gauge(
                    titulo: 'Humedad',
                    valor: ultima.humidity,
                    max: 100,
                    unidad: '%',
                    color: _colHum,
                  ),
                  _Gauge(
                    titulo: 'Calidad del aire',
                    valor: (ultima.airQuality ?? 0).toDouble(),
                    max: 4095,
                    unidad: 'MQ-2',
                    decimales: 0,
                    color: _colorAire(ultima.airQuality ?? 0),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _tarjeta('Temperatura y humedad (últimas ${datos.length} lecturas)',
                  _leyenda(), SizedBox(height: 260, child: _grafLinea(datos))),
              const SizedBox(height: 12),
              _tarjeta('Calidad del aire (MQ-2)', _leyendaAire(),
                  SizedBox(height: 220, child: _grafBarras(datos))),
            ],
          );
        },
      ),
    );
  }

  Widget _estado(Telemetria t) {
    final hora = TimeOfDay.fromDateTime(t.createdAt).format(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        const Chip(
          avatar: Icon(Icons.circle, color: Colors.green, size: 12),
          label: Text('ESP32 virtual · En línea'),
        ),
        Chip(avatar: const Icon(Icons.wifi, size: 16), label: Text('${t.rssi} dBm')),
        Chip(avatar: const Icon(Icons.schedule, size: 16), label: Text('Última: $hora')),
        Chip(
          avatar: Icon(Icons.notifications_active,
              size: 16, color: t.localAlarm ? Colors.red : null),
          label: Text(t.localAlarm ? 'LED/Buzzer ON' : 'LED/Buzzer OFF'),
        ),
      ],
    );
  }

  Widget _bannerAlarma(Telemetria t) => Card(
        color: Theme.of(context).colorScheme.errorContainer,
        margin: const EdgeInsets.only(top: 12),
        child: ListTile(
          leading: const Icon(Icons.warning_amber_rounded),
          title: const Text('High Temperature Alarm'),
          subtitle: Text('${t.temperature} °C supera el umbral de $umbralTemp °C'),
        ),
      );

  Widget _tarjeta(String titulo, Widget leyenda, Widget grafica) => Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 16, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              leyenda,
              const SizedBox(height: 16),
              grafica,
            ],
          ),
        ),
      );

  // La leyenda también es interactiva: tocar un chip oculta/muestra esa serie.
  Widget _leyenda() => Wrap(spacing: 8, children: [
        FilterChip(
          avatar: const CircleAvatar(backgroundColor: _colTemp, radius: 6),
          label: const Text('Temperatura (°C)'),
          selected: _verTemp,
          onSelected: (v) => setState(() => _verTemp = v),
        ),
        FilterChip(
          avatar: const CircleAvatar(backgroundColor: _colHum, radius: 6),
          label: const Text('Humedad (%)'),
          selected: _verHum,
          onSelected: (v) => setState(() => _verHum = v),
        ),
        const Chip(
          avatar: Icon(Icons.horizontal_rule, color: Colors.red),
          label: Text('Umbral 30 °C'),
        ),
      ]);

  Widget _leyendaAire() => const Wrap(spacing: 8, children: [
        Chip(avatar: CircleAvatar(backgroundColor: Colors.green, radius: 6), label: Text('Buena < 1000')),
        Chip(avatar: CircleAvatar(backgroundColor: Colors.amber, radius: 6), label: Text('Regular < 2000')),
        Chip(avatar: CircleAvatar(backgroundColor: Colors.red, radius: 6), label: Text('Mala ≥ 2000')),
      ]);

  static Color _colorAire(int v) =>
      v < 1000 ? Colors.green : v < 2000 ? Colors.amber : Colors.red;

  // Eje izquierdo: °C (0-50). Eje derecho: % (0-100). La humedad se dibuja
  // dividida entre 2 para compartir el área; el tooltip muestra el valor real.
  Widget _grafLinea(List<Telemetria> d) {
    LineChartBarData serie(double Function(Telemetria) y, Color c) => LineChartBarData(
          spots: [for (final t in d) FlSpot(t.id.toDouble(), y(t))],
          isCurved: true,
          preventCurveOverShooting: true,
          color: c,
          barWidth: 3,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(show: c == _colTemp, color: c.withValues(alpha: 0.08)),
        );
    final series = [
      if (_verTemp) (serie((t) => t.temperature, _colTemp), 'temp'),
      if (_verHum) (serie((t) => t.humidity / 2, _colHum), 'hum'),
    ];
    Widget eje(double v, TitleMeta meta, String Function(double) txt) => SideTitleWidget(
        meta: meta, child: Text(txt(v), style: const TextStyle(fontSize: 11)));

    return LineChart(
      duration: const Duration(milliseconds: 400),
      LineChartData(
        minX: d.first.id.toDouble(),
        maxX: d.last.id.toDouble(),
        minY: 0,
        maxY: 50,
        lineBarsData: [for (final s in series) s.$1],
        extraLinesData: ExtraLinesData(horizontalLines: [
          HorizontalLine(
            y: umbralTemp,
            color: Colors.red,
            strokeWidth: 1.5,
            dashArray: [6, 4],
          ),
        ]),
        gridData: const FlGridData(horizontalInterval: 10, verticalInterval: 5),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            axisNameWidget: const Text('°C', style: TextStyle(color: _colTemp)),
            sideTitles: SideTitles(
              showTitles: true,
              interval: 10,
              reservedSize: 32,
              getTitlesWidget: (v, m) => eje(v, m, (v) => v.toInt().toString()),
            ),
          ),
          rightTitles: AxisTitles(
            axisNameWidget: const Text('%', style: TextStyle(color: _colHum)),
            sideTitles: SideTitles(
              showTitles: true,
              interval: 10,
              reservedSize: 32,
              getTitlesWidget: (v, m) => eje(v, m, (v) => (v * 2).toInt().toString()),
            ),
          ),
          bottomTitles: AxisTitles(
            axisNameWidget: const Text('Lectura #', style: TextStyle(fontSize: 11)),
            sideTitles: SideTitles(
              showTitles: true,
              interval: 5,
              reservedSize: 24,
              getTitlesWidget: (v, m) => eje(v, m, (v) => v.toInt().toString()),
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => Colors.white,
            tooltipBorder: const BorderSide(color: Colors.black12),
            getTooltipItems: (spots) => [
              for (final s in spots)
                LineTooltipItem(
                  series[s.barIndex].$2 == 'temp'
                      ? '${s.y.toStringAsFixed(1)} °C'
                      : '${(s.y * 2).toStringAsFixed(1)} %',
                  TextStyle(color: s.bar.color, fontWeight: FontWeight.bold),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _grafBarras(List<Telemetria> d) {
    final ult = d.length > 12 ? d.sublist(d.length - 12) : d;
    return BarChart(
      duration: const Duration(milliseconds: 400),
      BarChartData(
        minY: 0,
        maxY: 4000, // el simulador llega a 3500; 4095 encimaba la etiqueta "4.1K"
        barGroups: [
          for (final t in ult)
            BarChartGroupData(x: t.id, barRods: [
              BarChartRodData(
                toY: (t.airQuality ?? 0).toDouble(),
                color: _colorAire(t.airQuality ?? 0),
                width: 14,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              ),
            ]),
        ],
        gridData: const FlGridData(drawVerticalLine: false, horizontalInterval: 1000),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(showTitles: true, interval: 1000, reservedSize: 40),
          ),
          bottomTitles: AxisTitles(
            axisNameWidget: const Text('Lectura #', style: TextStyle(fontSize: 11)),
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              getTitlesWidget: (v, m) => SideTitleWidget(
                  meta: m, child: Text('${v.toInt()}', style: const TextStyle(fontSize: 10))),
            ),
          ),
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => Colors.white,
            tooltipBorder: const BorderSide(color: Colors.black12),
            getTooltipItem: (g, _, rod, _) => BarTooltipItem(
                'Lectura #${g.x}\n${rod.toY.toInt()}',
                TextStyle(color: rod.color, fontWeight: FontWeight.bold)),
          ),
        ),
      ),
    );
  }
}

/// Indicador circular que anima suavemente del valor anterior al nuevo.
class _Gauge extends StatelessWidget {
  const _Gauge({
    required this.titulo,
    required this.valor,
    required this.max,
    required this.unidad,
    required this.color,
    this.decimales = 1,
  });

  final String titulo, unidad;
  final double valor, max;
  final Color color;
  final int decimales;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Text(titulo, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 12),
            TweenAnimationBuilder<double>(
              tween: Tween(end: valor),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOut,
              builder: (context, v, _) => SizedBox.square(
                dimension: 120,
                child: Stack(fit: StackFit.expand, children: [
                  CircularProgressIndicator(
                    value: (v / max).clamp(0, 1),
                    strokeWidth: 12,
                    strokeCap: StrokeCap.round,
                    color: color,
                    backgroundColor: color.withValues(alpha: 0.12),
                  ),
                  Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(v.toStringAsFixed(decimales),
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.bold, color: color)),
                      Text(unidad, style: Theme.of(context).textTheme.bodySmall),
                    ]),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

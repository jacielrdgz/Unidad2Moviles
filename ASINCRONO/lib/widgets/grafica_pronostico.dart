import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/pronostico.dart';
import '../utils/formato.dart';

/// Gráfica de línea con la temperatura de los próximos 5 días.
class GraficaPronostico extends StatelessWidget {
  final List<PuntoPronostico> puntos;
  const GraficaPronostico({super.key, required this.puntos});

  @override
  Widget build(BuildContext context) {
    if (puntos.isEmpty) return const SizedBox.shrink();
    final temps = puntos.map((p) => p.temperatura);
    const estilo = TextStyle(color: Colors.white70, fontSize: 12);

    return SizedBox(
      height: 200,
      child: LineChart(
        LineChartData(
          minY: (temps.reduce(min) - 2).floorToDouble(),
          maxY: (temps.reduce(max) + 2).ceilToDouble(),
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) =>
                const FlLine(color: Colors.white24, strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                getTitlesWidget: (valor, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text('${valor.round()}°', style: estilo),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                reservedSize: 28,
                getTitlesWidget: (valor, meta) {
                  final p = puntos[valor.toInt()];
                  // Una etiqueta por día, en el punto del mediodía.
                  if (p.fecha.hour < 12 || p.fecha.hour >= 15) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(diaCorto(p.fecha), style: estilo),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => Colors.black87,
              getTooltipItems: (spots) => spots.map((s) {
                final p = puntos[s.x.toInt()];
                return LineTooltipItem(
                  '${p.temperatura.round()}°C\n'
                  '${diaCorto(p.fecha)} ${hora(p.fecha)}',
                  const TextStyle(color: Colors.white),
                );
              }).toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: [
                for (var i = 0; i < puntos.length; i++)
                  FlSpot(i.toDouble(), puntos[i].temperatura),
              ],
              isCurved: true,
              preventCurveOverShooting: true,
              color: Colors.white,
              barWidth: 3,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.4),
                    Colors.white.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

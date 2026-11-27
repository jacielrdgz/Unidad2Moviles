import 'package:flutter/material.dart';

/// Indicador de carga: sol girando + CircularProgressIndicator + mensaje.
class Cargando extends StatefulWidget {
  final String mensaje;
  const Cargando({super.key, required this.mensaje});

  @override
  State<Cargando> createState() => _CargandoState();
}

class _CargandoState extends State<Cargando>
    with SingleTickerProviderStateMixin {
  late final _giro = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();

  @override
  void dispose() {
    _giro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RotationTransition(
            turns: _giro,
            child: const Icon(Icons.wb_sunny, size: 72, color: Colors.amber),
          ),
          const SizedBox(height: 24),
          const SizedBox.square(
            dimension: 28,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          const SizedBox(height: 16),
          Text(widget.mensaje, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}

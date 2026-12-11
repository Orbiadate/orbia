import 'package:flutter/material.dart';
import '../../core/temas.dart';
import '../../core/widgets/orbia_estado_vacio.dart';

/// Pestaña Mis reservas (Fase 1: estado vacío base).
class ReservasView extends StatelessWidget {
  const ReservasView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mis reservas')),
      body: const Padding(
        padding: EdgeInsets.all(AppTemas.espaciadoMd),
        child: OrbiaEstadoVacio(
          icono: Icons.event_available_outlined,
          titulo: 'Aún no tienes reservas',
          descripcion: 'Explora los restaurantes en Inicio para apartar tu mesa.',
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/temas.dart';
import '../../core/widgets/orbia_boton.dart';
import '../../core/widgets/orbia_estado_vacio.dart';
import '../../core/widgets/orbia_skeleton.dart';
import 'reservas_controller.dart';
import 'widgets/reserva_card_widget.dart';

/// Pestaña Mis reservas (lista del usuario, cancelación con confirmación y estado vacío).
class ReservasView extends StatefulWidget {
  const ReservasView({super.key});

  @override
  State<ReservasView> createState() => _ReservasViewState();
}

class _ReservasViewState extends State<ReservasView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      reservasController.cargarReservas();
    });
  }

  Future<void> _confirmarCancelacion(String reservaId) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancelar reserva'),
        content: const Text('¿Seguro que deseas cancelar esta reservación de mesa?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sí, cancelar')),
        ],
      ),
    );
    if (confirmar == true) {
      await reservasController.cancelarReserva(reservaId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mis reservas')),
      body: AnimatedBuilder(
        animation: reservasController,
        builder: (context, _) {
          if (reservasController.cargando && reservasController.reservas.isEmpty) {
            return const Padding(padding: EdgeInsets.all(AppTemas.espaciadoMd), child: OrbiaTarjetaSkeleton());
          }
          if (reservasController.error != null) {
            return Padding(
              padding: const EdgeInsets.all(AppTemas.espaciadoMd),
              child: OrbiaEstadoVacio(
                icono: Icons.error_outline,
                titulo: 'Error al cargar',
                descripcion: reservasController.error!,
                accion: OrbiaBoton(texto: 'Reintentar', onPressed: reservasController.cargarReservas),
              ),
            );
          }

          final lista = reservasController.reservas;
          if (lista.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(AppTemas.espaciadoMd),
              child: OrbiaEstadoVacio(
                icono: Icons.event_available_outlined,
                titulo: 'Aún no tienes reservas',
                descripcion: 'Explora los restaurantes en Inicio para apartar tu mesa.',
                accion: OrbiaBoton(texto: 'Explorar lugares', onPressed: () => context.go('/inicio')),
              ),
            );
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.all(AppTemas.espaciadoMd),
                children: lista
                    .map((r) => Padding(
                          padding: const EdgeInsets.only(bottom: AppTemas.espaciadoSm),
                          child: ReservaCardWidget(
                            reserva: r,
                            onCancelar: () => _confirmarCancelacion(r.id),
                          ),
                        ))
                    .toList(),
              ),
            ),
          );
        },
      ),
    );
  }
}

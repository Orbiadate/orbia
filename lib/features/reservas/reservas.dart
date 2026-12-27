import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/temas.dart';
import '../../core/widgets/orbia_boton.dart';
import '../../core/widgets/orbia_estado_vacio.dart';
import '../../core/widgets/orbia_skeleton.dart';
import 'reserva_modelos.dart';
import 'reservas_controller.dart';
import 'reservas_pura.dart';
import 'widgets/reserva_card_widget.dart';
import 'widgets/reserva_detalle_dialog.dart';

/// Pestaña Mis reservas: Próximas y Pasadas (Fase 6).
class ReservasView extends StatefulWidget {
  const ReservasView({super.key});

  @override
  State<ReservasView> createState() => _ReservasViewState();
}

class _ReservasViewState extends State<ReservasView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => reservasController.cargarReservas());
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
    if (confirmar != true) return;
    final res = await reservasController.cancelarReserva(reservaId);
    if (!mounted) return;
    if (!res.ok && res.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.error!)));
    }
  }

  void _abrirDetalle(Reserva r, bool puedeCancelar) {
    showDialog<void>(
      context: context,
      builder: (_) => ReservaDetalleDialog(
        reserva: r,
        puedeCancelar: puedeCancelar,
        onCancelar: () => _confirmarCancelacion(r.id),
      ),
    );
  }

  Widget _listaTab(
    List<Reserva> items, {
    required String tituloVacio,
    required String descVacio,
    required String uid,
    required String ahoraFecha,
    required String ahoraHora,
    bool mostrarAccionExplorar = false,
  }) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppTemas.espaciadoMd),
        child: OrbiaEstadoVacio(
          icono: Icons.event_available_outlined,
          titulo: tituloVacio,
          descripcion: descVacio,
          accion: mostrarAccionExplorar
              ? OrbiaBoton(texto: 'Explorar lugares', onPressed: () => context.go('/inicio'))
              : null,
        ),
      );
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.all(AppTemas.espaciadoMd),
          children: items.map((r) {
            final puede = puedeCancelarReserva(
              reserva: r,
              userId: uid,
              ahoraFecha: ahoraFecha,
              ahoraHora: ahoraHora,
            );
            return Padding(
              padding: const EdgeInsets.only(bottom: AppTemas.espaciadoSm),
              child: ReservaCardWidget(
                reserva: r,
                puedeCancelar: puede,
                onVerDetalle: () => _abrirDetalle(r, puede),
                onCancelar: () => _confirmarCancelacion(r.id),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mis reservas'),
          bottom: const TabBar(tabs: [Tab(text: 'Próximas'), Tab(text: 'Pasadas')]),
        ),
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
            final mc = ahoraMexicoCity();
            final sep = separarYOrdenarReservas(
              reservasController.reservas,
              ahoraFecha: mc.fecha,
              ahoraHora: mc.hora,
            );
            final uid = reservasController.usuarioId ?? '';
            return TabBarView(
              children: [
                _listaTab(
                  sep.proximas,
                  tituloVacio: 'No tienes reservas próximas',
                  descVacio: 'Explora los restaurantes en Inicio para apartar tu mesa.',
                  uid: uid,
                  ahoraFecha: mc.fecha,
                  ahoraHora: mc.hora,
                  mostrarAccionExplorar: true,
                ),
                _listaTab(
                  sep.pasadas,
                  tituloVacio: 'Sin reservas pasadas',
                  descVacio: 'Aquí aparecerán tus reservas anteriores o canceladas.',
                  uid: uid,
                  ahoraFecha: mc.fecha,
                  ahoraHora: mc.hora,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

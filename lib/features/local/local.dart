import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/rutas.dart';
import '../../core/temas.dart';
import '../../core/widgets/orbia_boton.dart';
import '../../core/widgets/orbia_estado_vacio.dart';
import '../../core/widgets/orbia_skeleton.dart';
import '../../core/widgets/orbia_tarjeta.dart';
import 'local_controller.dart';

/// Pantalla de detalle del local (Fase 3).
class LocalView extends StatefulWidget {
  final String? localId;
  const LocalView({super.key, this.localId});

  @override
  State<LocalView> createState() => _LocalViewState();
}

class _LocalViewState extends State<LocalView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      localController.cargarLocal(widget.localId ?? 'loc-tsf-1');
    });
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle del local'),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
      ),
      body: AnimatedBuilder(
        animation: localController,
        builder: (context, _) {
          if (localController.cargando) {
            return const Padding(
              padding: EdgeInsets.all(AppTemas.espaciadoMd),
              child: OrbiaTarjetaSkeleton(),
            );
          }
          if (localController.error != null || localController.local == null) {
            return Padding(
              padding: const EdgeInsets.all(AppTemas.espaciadoMd),
              child: OrbiaEstadoVacio(
                icono: Icons.error_outline,
                titulo: 'Local no disponible',
                descripcion: localController.error ?? 'Error desconocido',
                accion: OrbiaBoton(
                  texto: 'Reintentar',
                  onPressed: () => localController.cargarLocal(widget.localId ?? 'loc-tsf-1'),
                ),
              ),
            );
          }

          final local = localController.local!;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.all(AppTemas.espaciadoMd),
                children: [
                  OrbiaTarjeta(
                    padding: const EdgeInsets.all(AppTemas.espaciadoLg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(local.categoria.nombre, style: tema.textTheme.titleSmall),
                        const SizedBox(height: AppTemas.espaciadoXs),
                        Text(local.nombre, style: tema.textTheme.titleLarge),
                        const SizedBox(height: AppTemas.espaciadoMd),
                        Text(local.descripcion, style: tema.textTheme.bodyLarge),
                        const SizedBox(height: AppTemas.espaciadoLg),
                        Row(
                          children: [
                            const Icon(Icons.schedule, size: 18, color: AppTemas.primario),
                            const SizedBox(width: AppTemas.espaciadoSm),
                            Text(local.horario, style: tema.textTheme.bodyMedium),
                          ],
                        ),
                        const SizedBox(height: AppTemas.espaciadoSm),
                        Row(
                          children: [
                            const Icon(Icons.table_restaurant_outlined, size: 18, color: AppTemas.acento),
                            const SizedBox(width: AppTemas.espaciadoSm),
                            Text(
                              '${local.mesas} mesas · Aforo máx. ${local.aforo} personas',
                              style: tema.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTemas.espaciadoLg),
                  OrbiaBoton(
                    texto: 'Reservar manualmente',
                    icono: Icons.calendar_month,
                    onPressed: () => context.push('/reservar?localId=${local.id}'),
                  ),
                  if (chatIaActivo) ...[
                    const SizedBox(height: AppTemas.espaciadoSm),
                    OrbiaBoton(
                      texto: 'Reservar con IA',
                      icono: Icons.auto_awesome,
                      variante: OrbiaBotonVariante.secundario,
                      onPressed: () => context.push('/chat'),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

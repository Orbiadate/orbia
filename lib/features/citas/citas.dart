import 'package:flutter/material.dart';
import '../../core/temas.dart';
import 'citas_controller.dart';
import 'widgets/cita_card_widget.dart';

/// Pantalla de Citas del usuario autenticado
class CitasView extends StatefulWidget {
  const CitasView({super.key});

  @override
  State<CitasView> createState() => _CitasViewState();
}

class _CitasViewState extends State<CitasView> {
  @override
  void initState() {
    super.initState();
    citasController.cargarCitas();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Citas'),
      ),
      body: AnimatedBuilder(
        animation: citasController,
        builder: (context, _) {
          if (citasController.cargando && citasController.citas.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          final citas = citasController.citas;

          return ListView(
            padding: const EdgeInsets.all(AppTemas.espaciadoMd),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppTemas.espaciadoMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Gestión de Citas', style: tema.textTheme.titleMedium),
                      const SizedBox(height: AppTemas.espaciadoSm),
                      Text(
                        'Aquí podrás consultar tus citas agendadas, modificarlas o cancelarlas.',
                        style: tema.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTemas.espaciadoMd),
              if (citas.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppTemas.espaciadoLg),
                    child: Column(
                      children: [
                        const Icon(Icons.event_busy_outlined, size: 40, color: AppTemas.textoSecundario),
                        const SizedBox(height: AppTemas.espaciadoSm),
                        Text('Aún no tienes citas', style: tema.textTheme.titleMedium),
                        const SizedBox(height: AppTemas.espaciadoXs),
                        Text(
                          'Cuando reserves un servicio, tus citas aparecerán aquí.',
                          style: tema.textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...citas.map(
                  (cita) => Padding(
                    padding: const EdgeInsets.only(bottom: AppTemas.espaciadoSm),
                    child: CitaCardWidget(
                      cita: cita,
                      onCancelar: () => citasController.cancelarCita(cita['id']?.toString() ?? ''),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

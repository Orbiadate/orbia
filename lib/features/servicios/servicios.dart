import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/temas.dart';
import '../lugar/lugar.dart';
import '../lugar/lugar_controller.dart';
import 'servicios_controller.dart';
import 'widgets/servicio_card_widget.dart';

/// Pantalla de Servicios filtrados por el lugar seleccionado
class ServiciosView extends StatefulWidget {
  const ServiciosView({super.key});

  @override
  State<ServiciosView> createState() => _ServiciosViewState();
}

class _ServiciosViewState extends State<ServiciosView> {
  @override
  void initState() {
    super.initState();
    _inicializar();
  }

  Future<void> _inicializar() async {
    await lugarController.cargarLugares();
    await serviciosController.cargarServicios(lugarController.lugarSeleccionadoId);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Servicios')),
      body: AnimatedBuilder(
        animation: Listenable.merge([lugarController, serviciosController]),
        builder: (context, _) {
          final lugar = lugarController.lugarActual;
          final servicios = serviciosController.servicios;

          return ListView(
            padding: const EdgeInsets.all(AppTemas.espaciadoMd),
            children: [
              SelectorLugarWidget(
                onChanged: () => serviciosController.cargarServicios(lugarController.lugarSeleccionadoId),
              ),
              const SizedBox(height: AppTemas.espaciadoMd),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppTemas.espaciadoMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Servicios en ${lugar['nombre'] ?? 'Plaza'}', style: tema.textTheme.titleMedium),
                      const SizedBox(height: AppTemas.espaciadoXs),
                      Text(
                        'Explora las categorías y locales disponibles en este lugar.',
                        style: tema.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTemas.espaciadoSm),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => context.push('/lugar'),
                      icon: const Icon(Icons.place_outlined),
                      label: const Text('Locales y Categorías'),
                    ),
                  ),
                  const SizedBox(width: AppTemas.espaciadoSm),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => context.go('/citas'),
                      icon: const Icon(Icons.calendar_month),
                      label: const Text('Agendar Cita'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTemas.espaciadoMd),
              if (serviciosController.cargando)
                const Center(child: CircularProgressIndicator())
              else
                ...servicios.map(
                  (s) => Padding(
                    padding: const EdgeInsets.only(bottom: AppTemas.espaciadoSm),
                    child: ServicioCardWidget(
                      servicio: s,
                      onTap: () => context.go('/citas'),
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

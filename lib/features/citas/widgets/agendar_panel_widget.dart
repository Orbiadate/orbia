import 'package:flutter/material.dart';
import '../../../core/temas.dart';
import '../../auth/estado_sesion.dart';
import '../../lugar/lugar.dart';
import '../../lugar/lugar_controller.dart';
import '../citas_controller.dart';

/// Panel de agendado manual y con agente de IA respetando el lugar seleccionado
class AgendarPanelWidget extends StatefulWidget {
  const AgendarPanelWidget({super.key});

  @override
  State<AgendarPanelWidget> createState() => _AgendarPanelWidgetState();
}

class _AgendarPanelWidgetState extends State<AgendarPanelWidget> {
  final _mensajeCtrl = TextEditingController();
  final _servicioCtrl = TextEditingController();

  @override
  void dispose() {
    _mensajeCtrl.dispose();
    _servicioCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final lugarId = lugarController.lugarSeleccionadoId;
    final locales = lugarController.locales;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTemas.espaciadoMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Agendar Cita', style: tema.textTheme.titleMedium),
            const SizedBox(height: AppTemas.espaciadoSm),
            const SelectorLugarWidget(),
            const SizedBox(height: AppTemas.espaciadoSm),
            TextField(
              controller: _servicioCtrl,
              decoration: InputDecoration(
                labelText: 'Agendado manual: servicio (ej. Corte, Masaje)',
                hintText: locales.isNotEmpty ? 'Locales en ${lugarController.lugarActual['nombre']}' : null,
                prefixIcon: const Icon(Icons.design_services_outlined),
              ),
            ),
            const SizedBox(height: AppTemas.espaciadoSm),
            OutlinedButton(
              onPressed: () => citasController.consultarDisponibilidadBackend(
                lugarId: lugarId,
                servicio: _servicioCtrl.text.trim(),
              ),
              child: const Text('Buscar disponibilidad manual en este lugar'),
            ),
            const SizedBox(height: AppTemas.espaciadoMd),
            TextField(
              controller: _mensajeCtrl,
              decoration: const InputDecoration(
                labelText: 'Agente IA (ej. "Corte mañana en Plaza Norte")',
                prefixIcon: Icon(Icons.auto_awesome),
              ),
            ),
            const SizedBox(height: AppTemas.espaciadoSm),
            ElevatedButton(
              onPressed: () => citasController.procesarSolicitudIA(
                _mensajeCtrl.text.trim(),
                lugarId: lugarId,
              ),
              child: const Text('Consultar con Agente IA'),
            ),
            if (citasController.preguntaAclaracion != null) ...[
              const SizedBox(height: AppTemas.espaciadoSm),
              Text(citasController.preguntaAclaracion!, style: tema.textTheme.bodyLarge),
              const SizedBox(height: AppTemas.espaciadoXs),
              Wrap(
                spacing: AppTemas.espaciadoSm,
                children: citasController.candidatosLugar
                    .map((c) => ActionChip(
                          label: Text(c['nombre'].toString()),
                          onPressed: () => citasController.resolverAclaracionLugar(c['id'].toString()),
                        ))
                    .toList(),
              ),
            ],
            if (citasController.mensajeAsistente != null) ...[
              const SizedBox(height: AppTemas.espaciadoSm),
              Text(citasController.mensajeAsistente!, style: tema.textTheme.bodyMedium),
            ],
            if (citasController.horarioSugerido != null) ...[
              const SizedBox(height: AppTemas.espaciadoSm),
              ElevatedButton.icon(
                onPressed: () => citasController.confirmarCita(estadoSesion.nombreUsuario),
                icon: const Icon(Icons.check),
                label: Text(
                  'Confirmar ${citasController.horarioSugerido!['fecha']} ${citasController.horarioSugerido!['hora']}',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

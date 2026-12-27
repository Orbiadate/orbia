import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/temas.dart';
import '../../core/widgets/orbia_boton.dart';
import '../../core/widgets/orbia_campo_texto.dart';
import '../../core/widgets/orbia_chip.dart';
import '../../core/widgets/orbia_estado_vacio.dart';
import '../../core/widgets/orbia_tarjeta.dart';
import '../lugar/lugar_controller.dart';
import '../reservas/confirmacion_reserva.dart';
import '../reservas/widgets/croquis_mesas_widget.dart';
import 'chat_controller.dart';
import 'widgets/chat_burbuja_widget.dart';

/// Pantalla de reservación conversacional con IA (Fase 5).
class ChatView extends StatefulWidget {
  const ChatView({super.key});

  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _enviar([String? ejemplo]) {
    final texto = ejemplo ?? _ctrl.text;
    if (texto.trim().isEmpty) return;
    if (ejemplo == null) _ctrl.clear();
    chatController.enviarMensaje(texto);
  }

  void _irAManual() {
    final b = chatController.borrador;
    final params = <String, String>{};
    if (b.localId != null) params['localId'] = b.localId!;
    if (b.personas != null) params['personas'] = '${b.personas}';
    if (b.fecha != null) params['fecha'] = b.fecha!;
    if (b.hora != null) params['hora'] = b.hora!;
    context.push(Uri(path: '/reservar', queryParameters: params.isEmpty ? null : params).toString());
  }

  void _irAConfirmacion() {
    final local = chatController.localListo;
    final b = chatController.borrador;
    if (local == null || b.fecha == null || b.hora == null) return;
    final lugarNombre = lugarController.lugares.where((l) => l.id == local.lugarId).firstOrNull?.nombre ?? 'Colima';
    final nombres = chatController.mesasSeleccionadas
        .map((id) => local.croquisMesas.firstWhere((m) => m.id == id).nombre)
        .toList();
    context.push(
      '/confirmar-reserva',
      extra: DatosConfirmacionReserva(
        local: local,
        lugarNombre: lugarNombre,
        personas: b.personas ?? 2,
        fecha: b.fecha!,
        hora: b.hora!,
        mesaIds: List.from(chatController.mesasSeleccionadas),
        mesaNombre: nombres.join(', '),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Asistente IA'),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
        actions: [
          TextButton.icon(
            onPressed: _irAManual,
            icon: const Icon(Icons.tune, size: 18),
            label: const Text('Reservar manualmente'),
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: chatController,
        builder: (context, _) {
          final listo = chatController.croquis.isNotEmpty &&
              chatController.mesasSeleccionadas.length == chatController.necesarias;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Column(
                children: [
                  if (chatController.mensajesRestantes != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppTemas.espaciadoMd),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          'Mensajes restantes hoy: ${chatController.mensajesRestantes}',
                          style: tema.textTheme.bodySmall,
                        ),
                      ),
                    ),
                  Expanded(
                    child: chatController.mensajes.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(AppTemas.espaciadoMd),
                            child: OrbiaEstadoVacio(
                              icono: Icons.auto_awesome,
                              titulo: 'Reserva tu mesa con IA',
                              descripcion: 'Ejemplos: "Mesa para 6 mañana a las 8pm en la Terraza" o "Para 4 hoy a las 7pm en Apple".',
                              accion: Wrap(
                                spacing: AppTemas.espaciadoSm,
                                children: [
                                  OrbiaChip(
                                    etiqueta: 'Mesa para 6 mañana 8pm en la Terraza',
                                    onSelected: (_) => _enviar('Mesa para 6 mañana a las 8pm en la Terraza'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView(
                            padding: const EdgeInsets.all(AppTemas.espaciadoMd),
                            children: [
                              ...chatController.mensajes.map((m) => ChatBurbujaWidget(mensaje: m)),
                              if (chatController.cargando)
                                Text('ORBIA está escribiendo...', style: tema.textTheme.bodyMedium),
                              if (chatController.opcionesLocal.isNotEmpty)
                                Wrap(
                                  spacing: AppTemas.espaciadoSm,
                                  runSpacing: AppTemas.espaciadoSm,
                                  children: chatController.opcionesLocal
                                      .map((op) => OrbiaChip(etiqueta: op.nombre, onSelected: (_) => _enviar(op.nombre)))
                                      .toList(),
                                ),
                              if (chatController.mostrarManualSugerido) ...[
                                const SizedBox(height: AppTemas.espaciadoSm),
                                OrbiaBoton(texto: 'Reservar manualmente', variante: OrbiaBotonVariante.secundario, onPressed: _irAManual),
                              ],
                              if (chatController.opcionesHora.isNotEmpty)
                                Wrap(
                                  spacing: AppTemas.espaciadoSm,
                                  children: chatController.opcionesHora
                                      .map((h) => OrbiaChip(etiqueta: '$h hrs', onSelected: (_) => _enviar('A las $h hrs')))
                                      .toList(),
                                ),
                              if (chatController.horasAlternativas.isNotEmpty)
                                Wrap(
                                  spacing: AppTemas.espaciadoSm,
                                  children: chatController.horasAlternativas
                                      .map((h) => OrbiaChip(etiqueta: '$h hrs', onSelected: (_) => _enviar('A las $h hrs')))
                                      .toList(),
                                ),
                              if (chatController.error != null) ...[
                                const SizedBox(height: AppTemas.espaciadoSm),
                                Row(children: [
                                  Expanded(child: OrbiaBoton(texto: 'Reintentar', onPressed: chatController.reintentarUltimo)),
                                  const SizedBox(width: AppTemas.espaciadoSm),
                                  Expanded(child: OrbiaBoton(texto: 'Modo manual', variante: OrbiaBotonVariante.secundario, onPressed: _irAManual)),
                                ]),
                              ],
                              if (chatController.croquis.isNotEmpty) ...[
                                const SizedBox(height: AppTemas.espaciadoMd),
                                CroquisMesasWidget(
                                  mesas: chatController.croquis, seleccionadasIds: chatController.mesasSeleccionadas,
                                  necesarias: chatController.necesarias, estanJuntas: chatController.estanJuntas,
                                  onToggleMesa: chatController.toggleMesa,
                                  onElegirPorMi: chatController.usarSugeridas, onUsarSugeridas: chatController.usarSugeridas,
                                ),
                                const SizedBox(height: AppTemas.espaciadoMd),
                                OrbiaBoton(texto: 'Continuar a confirmación', icono: Icons.check_circle_outline, onPressed: listo ? _irAConfirmacion : null),
                              ],
                            ],
                          ),
                  ),
                  OrbiaTarjeta(
                    padding: const EdgeInsets.all(AppTemas.espaciadoSm),
                    child: Row(children: [
                      Expanded(child: OrbiaCampoTexto(controller: _ctrl, etiqueta: 'Escribe tu solicitud', hint: 'Ej. Mesa para 6 mañana a las 8pm...')),
                      const SizedBox(width: AppTemas.espaciadoSm),
                      IconButton(icon: const Icon(Icons.send, color: AppTemas.primario), onPressed: chatController.cargando ? null : () => _enviar()),
                    ]),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

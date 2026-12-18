import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/temas.dart';
import '../../core/widgets/orbia_boton.dart';
import '../../core/widgets/orbia_estado_vacio.dart';
import '../../core/widgets/orbia_skeleton.dart';
import '../../core/widgets/orbia_tarjeta.dart';
import '../local/local_controller.dart';
import '../lugar/lugar_controller.dart';
import '../lugar/lugar_modelos.dart';
import 'confirmacion_reserva.dart';
import 'disponibilidad_pura.dart';
import 'reserva_modelos.dart';
import 'reservas_controller.dart';
import 'widgets/horarios_selector_widget.dart';
import 'widgets/mesas_selector_widget.dart';

/// Flujo manual de reservación: personas, fecha, hora y elección de mesa.
class ReservarManualView extends StatefulWidget {
  final String? localId;
  const ReservarManualView({super.key, this.localId});

  @override
  State<ReservarManualView> createState() => _ReservarManualViewState();
}

class _ReservarManualViewState extends State<ReservarManualView> {
  int _personas = 2;
  late DateTime _fechaObj;
  String? _horaSeleccionada;
  String? _mesaSeleccionadaId;
  List<String> _horasDisponibles = [];
  List<String> _alternativas = [];
  List<Reserva> _existentes = [];
  List<MesaDisponibilidad> _mesasEvaluadas = [];
  String? _errorValidacion;
  bool _cargandoHoras = true;

  @override
  void initState() {
    super.initState();
    _fechaObj = DateTime.now().add(const Duration(days: 1));
    _cargar();
  }

  String get _fechaIso =>
      '${_fechaObj.year}-${_fechaObj.month.toString().padLeft(2, '0')}-${_fechaObj.day.toString().padLeft(2, '0')}';

  Future<void> _cargar() async {
    await localController.cargarLocal(widget.localId ?? 'loc-tsf-1');
    if (lugarController.lugares.isEmpty) await lugarController.cargarInicial();
    await _actualizarHorarios();
  }

  void _recalcularMesas(Local local) {
    if (_horaSeleccionada == null) { _mesasEvaluadas = []; _mesaSeleccionadaId = null; return; }
    _mesasEvaluadas = evaluarMesasParaHorario(
      local: local, personas: _personas, fecha: _fechaIso, hora: _horaSeleccionada!, reservasExistentes: _existentes,
    );
    final rec = _mesasEvaluadas.where((m) => m.esRecomendada && m.estaDisponible).firstOrNull;
    final actualValida = _mesasEvaluadas.any((m) => m.id == _mesaSeleccionadaId && m.estaDisponible);
    if (!actualValida) _mesaSeleccionadaId = rec?.id ?? _mesasEvaluadas.where((m) => m.estaDisponible).firstOrNull?.id;
  }

  Future<void> _actualizarHorarios() async {
    final local = localController.local;
    if (local == null) return;
    setState(() { _cargandoHoras = true; _errorValidacion = null; _alternativas = []; });
    final res = await reservasController.consultarHorarios(local: local, fecha: _fechaIso, personas: _personas);
    if (!mounted) return;
    setState(() {
      _horasDisponibles = res.disponibles;
      _existentes = res.existentes;
      if (_horaSeleccionada != null && !_horasDisponibles.contains(_horaSeleccionada)) {
        _alternativas = sugerirAlternativasCercanas(horaDeseada: _horaSeleccionada!, horasDisponibles: _horasDisponibles);
        _errorValidacion = 'No hay mesas disponibles a las $_horaSeleccionada para $_personas personas.';
        _horaSeleccionada = null;
      } else if (_horaSeleccionada == null && _horasDisponibles.isNotEmpty) {
        _horaSeleccionada = _horasDisponibles.first;
      }
      _recalcularMesas(local);
      _cargandoHoras = false;
    });
  }

  String _nombreLugar(String lugarId) =>
      lugarController.lugares.where((l) => l.id == lugarId).firstOrNull?.nombre ?? 'Colima';

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final elegida = await showDatePicker(
      context: context, initialDate: _fechaObj,
      firstDate: DateTime(hoy.year, hoy.month, hoy.day), lastDate: hoy.add(const Duration(days: 60)),
    );
    if (elegida != null) { setState(() => _fechaObj = elegida); await _actualizarHorarios(); }
  }

  void _irAConfirmacion(Local local) {
    final mesa = _mesasEvaluadas.where((m) => m.id == _mesaSeleccionadaId && m.estaDisponible).firstOrNull;
    if (_horaSeleccionada == null || mesa == null) {
      setState(() => _errorValidacion = 'Elige una hora y una mesa disponible para continuar.');
      return;
    }
    context.push('/confirmar-reserva', extra: DatosConfirmacionReserva(
      local: local, lugarNombre: _nombreLugar(local.lugarId), personas: _personas,
      fecha: _fechaIso, hora: _horaSeleccionada!, mesaId: mesa.id, mesaNombre: mesa.nombre,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Reservar mesa'), leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop())),
      body: AnimatedBuilder(
        animation: localController,
        builder: (context, _) {
          if (localController.cargando) return const Padding(padding: EdgeInsets.all(AppTemas.espaciadoMd), child: OrbiaTarjetaSkeleton());
          final local = localController.local;
          if (local == null) {
            return Padding(padding: const EdgeInsets.all(AppTemas.espaciadoMd), child: OrbiaEstadoVacio(icono: Icons.error_outline, titulo: 'Local no disponible', descripcion: localController.error ?? 'Error', accion: OrbiaBoton(texto: 'Reintentar', onPressed: _cargar)));
          }
          final maxCap = local.capacidadesMesas.reduce((a, b) => a > b ? a : b);
          final horasTotales = [for (var m = aMinutos(local.horaApertura); m < aMinutos(local.horaCierre); m += 60) aHHMM(m)];
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.all(AppTemas.espaciadoMd),
                children: [
                  OrbiaTarjeta(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(local.nombre, style: tema.textTheme.titleMedium), Text('${_nombreLugar(local.lugarId)} · ${local.horario}', style: tema.textTheme.bodyMedium)])),
                  const SizedBox(height: AppTemas.espaciadoMd),
                  OrbiaTarjeta(child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('Personas (máx. $maxCap)', style: tema.textTheme.titleSmall),
                    Row(children: [
                      IconButton(onPressed: _personas > 1 ? () { setState(() => _personas--); _actualizarHorarios(); } : null, icon: const Icon(Icons.remove_circle_outline)),
                      Text('$_personas', style: tema.textTheme.titleMedium),
                      IconButton(onPressed: _personas < maxCap ? () { setState(() => _personas++); _actualizarHorarios(); } : null, icon: const Icon(Icons.add_circle_outline)),
                    ]),
                  ])),
                  const SizedBox(height: AppTemas.espaciadoSm),
                  OrbiaTarjeta(onTap: _elegirFecha, child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Fecha: $_fechaIso', style: tema.textTheme.titleSmall), const Icon(Icons.calendar_today_outlined, color: AppTemas.primario)])),
                  const SizedBox(height: AppTemas.espaciadoMd),
                  Text('Horarios', style: tema.textTheme.titleSmall),
                  const SizedBox(height: AppTemas.espaciadoSm),
                  if (_cargandoHoras) const OrbiaTarjetaSkeleton()
                  else HorariosSelectorWidget(
                    horasTotales: horasTotales, horasDisponibles: _horasDisponibles, alternativas: _alternativas,
                    horaSeleccionada: _horaSeleccionada, errorValidacion: _errorValidacion,
                    onTapHora: (h, libre) => setState(() {
                      if (libre) { _horaSeleccionada = h; _errorValidacion = null; _alternativas = []; _recalcularMesas(local); }
                      else { _horaSeleccionada = null; _mesasEvaluadas = []; _mesaSeleccionadaId = null; _errorValidacion = 'No hay lugar disponible a las $h.'; _alternativas = sugerirAlternativasCercanas(horaDeseada: h, horasDisponibles: _horasDisponibles); }
                    }),
                    onTapAlternativa: (alt) => setState(() { _horaSeleccionada = alt; _errorValidacion = null; _alternativas = []; _recalcularMesas(local); }),
                  ),
                  if (_mesasEvaluadas.isNotEmpty) ...[
                    const SizedBox(height: AppTemas.espaciadoMd),
                    MesasSelectorWidget(mesas: _mesasEvaluadas, mesaSeleccionadaId: _mesaSeleccionadaId, onSeleccionar: (m) => setState(() => _mesaSeleccionadaId = m.id)),
                  ],
                  const SizedBox(height: AppTemas.espaciadoLg),
                  OrbiaBoton(texto: 'Continuar', icono: Icons.arrow_forward, onPressed: () => _irAConfirmacion(local)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

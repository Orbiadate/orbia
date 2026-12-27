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
import 'widgets/croquis_mesas_widget.dart';
import 'widgets/horarios_selector_widget.dart';

/// Flujo manual de reservación: personas, fecha, hora y selección en croquis.
class ReservarManualView extends StatefulWidget {
  final String? localId, fechaInicial, horaInicial;
  final int? personasInicial;
  const ReservarManualView({super.key, this.localId, this.personasInicial, this.fechaInicial, this.horaInicial});

  @override
  State<ReservarManualView> createState() => _ReservarManualViewState();
}

class _ReservarManualViewState extends State<ReservarManualView> {
  int _personas = 2;
  late DateTime _fechaObj;
  String? _horaSeleccionada;
  List<String> _mesasSeleccionadas = [];
  List<String> _horasDisponibles = [];
  List<String> _alternativas = [];
  List<Reserva> _existentes = [];
  List<MesaCroquisEstado> _croquis = [];
  List<Mesa> _sugeridas = [];
  bool _estanJuntas = true;
  String? _errorValidacion;
  bool _cargandoHoras = true;

  @override
  void initState() {
    super.initState();
    _personas = (widget.personasInicial != null && widget.personasInicial! > 0) ? widget.personasInicial! : 2;
    _fechaObj = DateTime.tryParse(widget.fechaInicial ?? '') ?? DateTime.now().add(const Duration(days: 1));
    _horaSeleccionada = widget.horaInicial;
    WidgetsBinding.instance.addPostFrameCallback((_) => _cargar());
  }

  String get _fechaIso =>
      '${_fechaObj.year}-${_fechaObj.month.toString().padLeft(2, '0')}-${_fechaObj.day.toString().padLeft(2, '0')}';

  Future<void> _cargar() async {
    await localController.cargarLocal(widget.localId ?? 'loc-tsf-1');
    if (lugarController.lugares.isEmpty) await lugarController.cargarInicial();
    await _actualizarHorarios();
    if (mounted && _horaSeleccionada != null && _horasDisponibles.contains(_horaSeleccionada) && localController.local != null) {
      setState(() => _recalcularCroquis(localController.local!));
    }
  }

  void _recalcularCroquis(Local local) {
    if (_horaSeleccionada == null) { _croquis = []; _mesasSeleccionadas = []; _sugeridas = []; return; }
    final necesarias = mesasNecesarias(_personas);
    final base = evaluarMesasCroquis(local: local, fecha: _fechaIso, hora: _horaSeleccionada!, reservasExistentes: _existentes);
    final libres = base.where((e) => e.estaLibre).map((e) => e.mesa).toList();
    _sugeridas = elegirGrupoMasCercano(mesasLibres: libres, necesarias: necesarias);
    _croquis = evaluarMesasCroquis(
      local: local, fecha: _fechaIso, hora: _horaSeleccionada!,
      reservasExistentes: _existentes, recomendadasIds: _sugeridas.map((m) => m.id).toList(),
    );
    _mesasSeleccionadas = _mesasSeleccionadas
        .where((id) => _croquis.any((e) => e.mesa.id == id && e.estaLibre))
        .take(necesarias)
        .toList();
    _evaluarCercania(local);
  }

  void _evaluarCercania(Local local) {
    final elegidas = _mesasSeleccionadas
        .map((id) => local.croquisMesas.firstWhere((m) => m.id == id))
        .toList();
    _estanJuntas = elegidas.length < mesasNecesarias(_personas) || estanMesasJuntas(elegidas);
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
        _errorValidacion = 'No alcanzan las mesas libres a las $_horaSeleccionada para $_personas personas.';
        _horaSeleccionada = null;
      } else if (_horaSeleccionada == null && _horasDisponibles.isNotEmpty) {
        _horaSeleccionada = _horasDisponibles.first;
      }
      _recalcularCroquis(local);
      _cargandoHoras = false;
    });
  }

  String _nombreLugar(String lugarId) =>
      lugarController.lugares.where((l) => l.id == lugarId).firstOrNull?.nombre ?? 'Colima';

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final elegida = await showDatePicker(context: context, initialDate: _fechaObj, firstDate: DateTime(hoy.year, hoy.month, hoy.day), lastDate: hoy.add(const Duration(days: 60)));
    if (elegida != null) { setState(() => _fechaObj = elegida); await _actualizarHorarios(); }
  }

  void _toggleMesa(Local local, String mesaId) {
    final necesarias = mesasNecesarias(_personas);
    setState(() {
      if (_mesasSeleccionadas.contains(mesaId)) { _mesasSeleccionadas.remove(mesaId); }
      else if (_mesasSeleccionadas.length < necesarias) { _mesasSeleccionadas.add(mesaId); }
      _evaluarCercania(local);
    });
  }

  void _irAConfirmacion(Local local) {
    final nombres = _mesasSeleccionadas.map((id) => local.croquisMesas.firstWhere((m) => m.id == id).nombre).toList();
    context.push('/confirmar-reserva', extra: DatosConfirmacionReserva(
      local: local, lugarNombre: _nombreLugar(local.lugarId), personas: _personas,
      fecha: _fechaIso, hora: _horaSeleccionada!, mesaIds: List.from(_mesasSeleccionadas), mesaNombre: nombres.join(', '),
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
          if (local == null) return Padding(padding: const EdgeInsets.all(AppTemas.espaciadoMd), child: OrbiaEstadoVacio(icono: Icons.error_outline, titulo: 'Local no disponible', descripcion: localController.error ?? 'Error', accion: OrbiaBoton(texto: 'Reintentar', onPressed: _cargar)));
          final maxCap = local.croquisMesas.length * 4;
          final necesarias = mesasNecesarias(_personas);
          final horasTotales = [for (var m = aMinutos(local.horaApertura); m < aMinutos(local.horaCierre); m += 60) aHHMM(m)];
          final completo = _horaSeleccionada != null && _mesasSeleccionadas.length == necesarias;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.all(AppTemas.espaciadoMd),
                children: [
                  OrbiaTarjeta(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(local.nombre, style: tema.textTheme.titleMedium), Text('${_nombreLugar(local.lugarId)} · ${local.horario}', style: tema.textTheme.bodyMedium)])),
                  const SizedBox(height: AppTemas.espaciadoSm),
                  OrbiaTarjeta(child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('Personas ($necesarias mesa${necesarias > 1 ? 's' : ''})', style: tema.textTheme.titleSmall),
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
                    horasTotales: horasTotales, horasDisponibles: _horasDisponibles, alternativas: _alternativas, horaSeleccionada: _horaSeleccionada, errorValidacion: _errorValidacion,
                    onTapHora: (h, libre) => setState(() {
                      if (libre) { _horaSeleccionada = h; _errorValidacion = null; _alternativas = []; _recalcularCroquis(local); }
                      else { _horaSeleccionada = null; _croquis = []; _mesasSeleccionadas = []; _errorValidacion = 'No alcanzan las mesas a las $h.'; _alternativas = sugerirAlternativasCercanas(horaDeseada: h, horasDisponibles: _horasDisponibles); }
                    }),
                    onTapAlternativa: (alt) => setState(() { _horaSeleccionada = alt; _errorValidacion = null; _alternativas = []; _recalcularCroquis(local); }),
                  ),
                  if (_croquis.isNotEmpty) ...[
                    const SizedBox(height: AppTemas.espaciadoMd),
                    CroquisMesasWidget(
                      mesas: _croquis, seleccionadasIds: _mesasSeleccionadas, necesarias: necesarias, estanJuntas: _estanJuntas,
                      onToggleMesa: (id) => _toggleMesa(local, id),
                      onElegirPorMi: () => setState(() { _mesasSeleccionadas = _sugeridas.map((m) => m.id).toList(); _evaluarCercania(local); }),
                      onUsarSugeridas: () => setState(() { _mesasSeleccionadas = _sugeridas.map((m) => m.id).toList(); _evaluarCercania(local); }),
                    ),
                  ],
                  const SizedBox(height: AppTemas.espaciadoLg),
                  OrbiaBoton(texto: 'Continuar', icono: Icons.arrow_forward, onPressed: completo ? () => _irAConfirmacion(local) : null),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

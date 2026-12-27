import 'package:flutter/foundation.dart';
import '../lugar/lugar_modelos.dart';
import 'disponibilidad_pura.dart';
import 'reserva_modelos.dart';
import 'reservas_pura.dart';
import 'reservas_repositorio.dart';

/// Controlador del dominio reservas separado estrictamente por userId.
class ReservasController extends ChangeNotifier {
  ReservasRepositorio _repositorio;

  ReservasController({ReservasRepositorio? repositorio})
      : _repositorio = repositorio ?? LocalReservasRepositorio();

  String? _usuarioId;
  bool _cargando = false;
  String? _error;
  List<Reserva> _reservas = [];

  String? get usuarioId => _usuarioId;
  bool get cargando => _cargando;
  String? get error => _error;
  List<Reserva> get reservas => _usuarioId == null ? const [] : List.unmodifiable(_reservas);

  void configurarRepositorio(ReservasRepositorio repo) => _repositorio = repo;

  void establecerUsuario(String? userId) {
    _usuarioId = userId;
    _reservas = [];
    _error = null;
    if (userId != null && userId.isNotEmpty) {
      cargarReservas();
    } else {
      notifyListeners();
    }
  }

  void limpiarEstado() {
    _usuarioId = null;
    _reservas = [];
    _error = null;
    _cargando = false;
    notifyListeners();
  }

  Future<void> cargarReservas() async {
    final uid = _usuarioId;
    if (uid == null || uid.isEmpty) {
      _reservas = [];
      notifyListeners();
      return;
    }
    _cargando = true;
    _error = null;
    notifyListeners();
    try {
      _reservas = await _repositorio.listarPorUsuario(uid);
    } catch (_) {
      _error = 'No pudimos cargar tus reservas.';
    }
    _cargando = false;
    notifyListeners();
  }

  Future<({List<String> disponibles, List<Reserva> existentes})> consultarHorarios({
    required Local local,
    required String fecha,
    required int personas,
    DateTime? ahora,
  }) async {
    final ref = ahora ?? DateTime.now();
    final ahoraFecha = '${ref.year}-${ref.month.toString().padLeft(2, '0')}-${ref.day.toString().padLeft(2, '0')}';
    final ahoraHora = '${ref.hour.toString().padLeft(2, '0')}:${ref.minute.toString().padLeft(2, '0')}';
    final existentes = await _repositorio.listarPorLocalYFecha(local.id, fecha);
    final disponibles = calcularHorasDisponibles(
      fecha: fecha, personas: personas, local: local,
      reservasExistentes: existentes, ahoraFecha: ahoraFecha, ahoraHora: ahoraHora,
    );
    return (disponibles: disponibles, existentes: existentes);
  }

  Future<({bool ok, String? error, List<String> alternativas, Reserva? reserva})> confirmarReserva({
    required Local local,
    required String lugarNombre,
    required int personas,
    required String fecha,
    required String hora,
    required List<String> mesaIds,
    DateTime? ahora,
  }) async {
    final uid = _usuarioId;
    if (uid == null || uid.isEmpty) {
      return (ok: false, error: 'Inicia sesión para confirmar tu reserva.', alternativas: const <String>[], reserva: null);
    }
    final ref = ahora ?? DateTime.now();
    final ahoraFecha = '${ref.year}-${ref.month.toString().padLeft(2, '0')}-${ref.day.toString().padLeft(2, '0')}';
    final ahoraHora = '${ref.hour.toString().padLeft(2, '0')}:${ref.minute.toString().padLeft(2, '0')}';

    final existentes = await _repositorio.listarPorLocalYFecha(local.id, fecha);
    final validacion = validarSeleccionMesas(
      local: local, personas: personas, fecha: fecha, hora: hora,
      mesaIds: mesaIds, reservasExistentes: existentes, ahoraFecha: ahoraFecha, ahoraHora: ahoraHora,
    );
    if (validacion.error != null) {
      final disponibles = calcularHorasDisponibles(
        fecha: fecha, personas: personas, local: local,
        reservasExistentes: existentes, ahoraFecha: ahoraFecha, ahoraHora: ahoraHora,
      );
      final alts = sugerirAlternativasCercanas(horaDeseada: hora, horasDisponibles: disponibles);
      return (ok: false, error: validacion.error, alternativas: alts, reserva: null);
    }

    final nombres = mesaIds
        .map((id) => local.croquisMesas.firstWhere((m) => m.id == id).nombre)
        .toList();

    final nueva = Reserva(
      id: 'res-${ref.microsecondsSinceEpoch}',
      userId: uid,
      localId: local.id,
      localNombre: local.nombre,
      lugarId: local.lugarId,
      lugarNombre: lugarNombre,
      personas: personas,
      fecha: fecha,
      hora: hora,
      mesaIds: List<String>.unmodifiable(mesaIds),
      mesaAsignada: nombres.join(', '),
      estado: 'confirmada',
    );
    await _repositorio.crearReserva(nueva);
    await cargarReservas();
    return (ok: true, error: null, alternativas: const <String>[], reserva: nueva);
  }

  Future<({bool ok, String? error})> cancelarReserva(String reservaId, {DateTime? ahora}) async {
    final uid = _usuarioId;
    if (uid == null) return (ok: false, error: 'Inicia sesión para cancelar.');
    final idx = _reservas.indexWhere((r) => r.id == reservaId);
    if (idx < 0) return (ok: false, error: 'No puedes cancelar una reserva que no te pertenece.');
    final mc = ahoraMexicoCity(ahora);
    final err = validarPuedeCancelar(
      reserva: _reservas[idx],
      userId: uid,
      ahoraFecha: mc.fecha,
      ahoraHora: mc.hora,
    );
    if (err != null) return (ok: false, error: err);
    await _repositorio.cancelarReserva(reservaId, uid);
    await cargarReservas();
    return (ok: true, error: null);
  }
}

final reservasController = ReservasController();

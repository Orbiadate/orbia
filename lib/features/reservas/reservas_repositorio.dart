import 'reserva_modelos.dart';

/// Contrato desacoplado de reservas (listo para Supabase en Fase C).
abstract class ReservasRepositorio {
  Future<List<Reserva>> listarPorUsuario(String userId);
  Future<List<Reserva>> listarPorLocalYFecha(String localId, String fecha);
  Future<Reserva> crearReserva(Reserva reserva);
  Future<Reserva> cancelarReserva(String reservaId, String userId);
}

class LocalReservasRepositorio implements ReservasRepositorio {
  final List<Reserva> _almacen = [];

  @override
  Future<List<Reserva>> listarPorUsuario(String userId) async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    return List<Reserva>.unmodifiable(
      _almacen.where((r) => r.userId == userId),
    );
  }

  @override
  Future<List<Reserva>> listarPorLocalYFecha(String localId, String fecha) async {
    return List<Reserva>.unmodifiable(
      _almacen.where((r) => r.localId == localId && r.fecha == fecha),
    );
  }

  @override
  Future<Reserva> crearReserva(Reserva reserva) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    _almacen.add(reserva);
    return reserva;
  }

  @override
  Future<Reserva> cancelarReserva(String reservaId, String userId) async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    final idx = _almacen.indexWhere((r) => r.id == reservaId && r.userId == userId);
    if (idx < 0) throw StateError('Reserva no encontrada');
    final cancelada = _almacen[idx].copyWith(estado: 'cancelada');
    _almacen[idx] = cancelada;
    return cancelada;
  }
}

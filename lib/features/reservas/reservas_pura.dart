import 'reserva_modelos.dart';

/// Fecha y hora actuales en zona horaria America/Mexico_City (UTC-6).
({String fecha, String hora}) ahoraMexicoCity([DateTime? referencia]) {
  final mc = (referencia ?? DateTime.now()).toUtc().subtract(const Duration(hours: 6));
  final f = '${mc.year}-${mc.month.toString().padLeft(2, '0')}-${mc.day.toString().padLeft(2, '0')}';
  final h = '${mc.hour.toString().padLeft(2, '0')}:${mc.minute.toString().padLeft(2, '0')}';
  return (fecha: f, hora: h);
}

int _compararFechaHora(Reserva a, Reserva b) {
  final cmpFecha = a.fecha.compareTo(b.fecha);
  return cmpFecha != 0 ? cmpFecha : a.hora.compareTo(b.hora);
}

/// True si la reserva está confirmada y su fecha/hora es igual o posterior al momento actual.
bool esReservaProxima(Reserva r, String ahoraFecha, String ahoraHora) {
  if (r.estaCancelada) return false;
  final cmpFecha = r.fecha.compareTo(ahoraFecha);
  if (cmpFecha > 0) return true;
  if (cmpFecha < 0) return false;
  return r.hora.compareTo(ahoraHora) >= 0;
}

/// Separa en Próximas (ascendente) y Pasadas (descendente, incluyendo canceladas).
({List<Reserva> proximas, List<Reserva> pasadas}) separarYOrdenarReservas(
  List<Reserva> reservas, {
  required String ahoraFecha,
  required String ahoraHora,
}) {
  final proximas = <Reserva>[];
  final pasadas = <Reserva>[];
  for (final r in reservas) {
    if (esReservaProxima(r, ahoraFecha, ahoraHora)) {
      proximas.add(r);
    } else {
      pasadas.add(r);
    }
  }
  proximas.sort(_compararFechaHora);
  pasadas.sort((a, b) => _compararFechaHora(b, a));
  return (proximas: List.unmodifiable(proximas), pasadas: List.unmodifiable(pasadas));
}

/// Regla pura de cancelación: pertenece al usuario, está confirmada y es futura.
String? validarPuedeCancelar({
  required Reserva reserva,
  required String userId,
  required String ahoraFecha,
  required String ahoraHora,
}) {
  if (reserva.userId != userId) {
    return 'No puedes cancelar una reserva que no te pertenece.';
  }
  if (reserva.estaCancelada) {
    return 'Esta reserva ya fue cancelada.';
  }
  if (!esReservaProxima(reserva, ahoraFecha, ahoraHora)) {
    return 'Solo puedes cancelar reservas próximas.';
  }
  return null;
}

bool puedeCancelarReserva({
  required Reserva reserva,
  required String userId,
  required String ahoraFecha,
  required String ahoraHora,
}) =>
    validarPuedeCancelar(
      reserva: reserva,
      userId: userId,
      ahoraFecha: ahoraFecha,
      ahoraHora: ahoraHora,
    ) ==
    null;

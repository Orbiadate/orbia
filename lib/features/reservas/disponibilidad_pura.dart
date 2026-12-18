import '../lugar/lugar_modelos.dart';
import 'reserva_modelos.dart';

// Funciones 100% puras para disponibilidad de mesas, validaciones y alternativas.

enum EstadoMesa { disponible, ocupada, capacidadInsuficiente }

class MesaDisponibilidad {
  final String id;
  final String nombre;
  final int capacidad;
  final EstadoMesa estado;
  final String? motivo;
  final bool esRecomendada;

  const MesaDisponibilidad({
    required this.id,
    required this.nombre,
    required this.capacidad,
    required this.estado,
    this.motivo,
    this.esRecomendada = false,
  });

  bool get estaDisponible => estado == EstadoMesa.disponible;
}

int aMinutos(String hhmm) {
  final partes = hhmm.trim().split(':');
  if (partes.length != 2) return -1;
  final h = int.tryParse(partes[0]);
  final m = int.tryParse(partes[1]);
  if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) return -1;
  return h * 60 + m;
}

String aHHMM(int minutos) {
  final h = (minutos ~/ 60).toString().padLeft(2, '0');
  final m = (minutos % 60).toString().padLeft(2, '0');
  return '$h:$m';
}

bool esFechaPasada(String fecha, String ahoraFecha) => fecha.compareTo(ahoraFecha) < 0;

bool esHoraPasada(String fecha, String hora, String ahoraFecha, String ahoraHora) {
  if (esFechaPasada(fecha, ahoraFecha)) return true;
  if (fecha == ahoraFecha) return aMinutos(hora) <= aMinutos(ahoraHora);
  return false;
}

/// Evalúa todas las mesas del local para una fecha, hora y número de personas,
/// indicando estado (disponible / ocupada / capacidad insuficiente) y mesa recomendada.
List<MesaDisponibilidad> evaluarMesasParaHorario({
  required Local local,
  required int personas,
  required String fecha,
  required String hora,
  required List<Reserva> reservasExistentes,
}) {
  final ocupadasIds = reservasExistentes
      .where((r) => !r.estaCancelada && r.localId == local.id && r.fecha == fecha && r.hora == hora)
      .map((r) => r.mesaId.isNotEmpty ? r.mesaId : r.mesaAsignada)
      .toSet();

  String? recomendadaId;
  int? menorCap;
  for (var i = 0; i < local.capacidadesMesas.length; i++) {
    final id = 'mesa-${i + 1}';
    final nombre = 'Mesa ${i + 1} (${local.capacidadesMesas[i]}p)';
    final cap = local.capacidadesMesas[i];
    final ocupada = ocupadasIds.contains(id) || ocupadasIds.contains(nombre);
    if (!ocupada && cap >= personas && (menorCap == null || cap < menorCap)) {
      menorCap = cap;
      recomendadaId = id;
    }
  }

  return List<MesaDisponibilidad>.generate(local.capacidadesMesas.length, (i) {
    final id = 'mesa-${i + 1}';
    final cap = local.capacidadesMesas[i];
    final nombre = 'Mesa ${i + 1} (${cap}p)';
    final ocupada = ocupadasIds.contains(id) || ocupadasIds.contains(nombre);

    if (ocupada) {
      return MesaDisponibilidad(
        id: id,
        nombre: nombre,
        capacidad: cap,
        estado: EstadoMesa.ocupada,
        motivo: 'Ocupada',
      );
    }
    if (cap < personas) {
      return MesaDisponibilidad(
        id: id,
        nombre: nombre,
        capacidad: cap,
        estado: EstadoMesa.capacidadInsuficiente,
        motivo: 'Máx. $cap personas',
      );
    }
    return MesaDisponibilidad(
      id: id,
      nombre: nombre,
      capacidad: cap,
      estado: EstadoMesa.disponible,
      esRecomendada: id == recomendadaId,
    );
  });
}

/// Valida datos generales y que la mesa específica siga disponible (evita doble reserva).
String? validarReservaConMesa({
  required int personas,
  required String fecha,
  required String hora,
  required String mesaId,
  required Local local,
  required List<Reserva> reservasExistentes,
  required String ahoraFecha,
  required String ahoraHora,
}) {
  final maxCap = local.capacidadesMesas.isEmpty
      ? 1
      : local.capacidadesMesas.reduce((a, b) => a > b ? a : b);

  if (personas < 1) return 'Debe ser al menos 1 persona.';
  if (personas > maxCap) return 'Máximo $maxCap personas por mesa en este local.';
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(fecha)) return 'Selecciona una fecha válida.';
  if (esFechaPasada(fecha, ahoraFecha)) return 'No puedes reservar en una fecha pasada.';

  final minHora = aMinutos(hora);
  if (minHora < 0 || minHora < aMinutos(local.horaApertura) || minHora >= aMinutos(local.horaCierre)) {
    return 'El horario debe estar entre ${local.horaApertura} y ${local.horaCierre}.';
  }
  if (esHoraPasada(fecha, hora, ahoraFecha, ahoraHora)) {
    return 'Esa hora ya pasó para el día de hoy.';
  }

  final mesas = evaluarMesasParaHorario(
    local: local,
    personas: personas,
    fecha: fecha,
    hora: hora,
    reservasExistentes: reservasExistentes,
  );
  final elegida = mesas.where((m) => m.id == mesaId).firstOrNull;
  if (elegida == null) return 'La mesa seleccionada no existe en este local.';
  if (!elegida.estaDisponible) {
    return 'La ${elegida.nombre} no está disponible (${elegida.motivo ?? 'ocupada'}).';
  }
  return null;
}

/// Calcula todas las horas disponibles (intervalos de 60 min) para un local, fecha y personas.
List<String> calcularHorasDisponibles({
  required String fecha,
  required int personas,
  required Local local,
  required List<Reserva> reservasExistentes,
  required String ahoraFecha,
  required String ahoraHora,
}) {
  if (esFechaPasada(fecha, ahoraFecha) || personas < 1) return const [];
  final apertura = aMinutos(local.horaApertura);
  final cierre = aMinutos(local.horaCierre);
  if (apertura < 0 || cierre <= apertura) return const [];

  final disponibles = <String>[];
  for (var min = apertura; min < cierre; min += 60) {
    final hora = aHHMM(min);
    if (esHoraPasada(fecha, hora, ahoraFecha, ahoraHora)) continue;
    final mesas = evaluarMesasParaHorario(
      local: local,
      personas: personas,
      fecha: fecha,
      hora: hora,
      reservasExistentes: reservasExistentes,
    );
    if (mesas.any((m) => m.estaDisponible)) disponibles.add(hora);
  }
  return disponibles;
}

/// Devuelve hasta 3 horas alternativas más cercanas cuando no hay mesas disponibles.
List<String> sugerirAlternativasCercanas({
  required String horaDeseada,
  required List<String> horasDisponibles,
}) {
  final objetivo = aMinutos(horaDeseada);
  if (objetivo < 0 || horasDisponibles.isEmpty) return const [];
  final ordenadas = [...horasDisponibles]
    ..sort((a, b) => (aMinutos(a) - objetivo).abs().compareTo((aMinutos(b) - objetivo).abs()));
  return ordenadas.take(3).toList();
}

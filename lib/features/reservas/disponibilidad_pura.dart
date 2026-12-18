import 'dart:math';
import '../lugar/lugar_modelos.dart';
import 'reserva_modelos.dart';

// Funciones 100% puras para capacidad (4 por mesa), croquis, cercanía y validaciones.

class MesaCroquisEstado {
  final Mesa mesa;
  final bool ocupada;
  final bool esRecomendada;

  const MesaCroquisEstado({
    required this.mesa,
    required this.ocupada,
    this.esRecomendada = false,
  });

  bool get estaLibre => !ocupada;
}

int mesasNecesarias(int personas) => personas <= 0 ? 1 : (personas + 3) ~/ 4;

int aMinutos(String hhmm) {
  final partes = hhmm.trim().split(':');
  if (partes.length != 2) return -1;
  final h = int.tryParse(partes[0]);
  final m = int.tryParse(partes[1]);
  if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) return -1;
  return h * 60 + m;
}

String aHHMM(int minutos) =>
    '${(minutos ~/ 60).toString().padLeft(2, '0')}:${(minutos % 60).toString().padLeft(2, '0')}';

bool esFechaPasada(String fecha, String ahoraFecha) => fecha.compareTo(ahoraFecha) < 0;

bool esHoraPasada(String fecha, String hora, String ahoraFecha, String ahoraHora) {
  if (esFechaPasada(fecha, ahoraFecha)) return true;
  if (fecha == ahoraFecha) return aMinutos(hora) <= aMinutos(ahoraHora);
  return false;
}

double distanciaMesas(Mesa a, Mesa b) => sqrt(pow(a.x - b.x, 2) + pow(a.y - b.y, 2));

/// Devuelve el grupo de N mesas libres más cercano entre sí en el croquis.
List<Mesa> elegirGrupoMasCercano({required List<Mesa> mesasLibres, required int necesarias}) {
  if (necesarias <= 0 || mesasLibres.length < necesarias) return const [];
  if (necesarias == 1) return [mesasLibres.first];

  List<Mesa> mejorGrupo = const [];
  var mejorScore = double.infinity;

  for (final ancla in mesasLibres) {
    final ordenadas = [...mesasLibres]
      ..sort((a, b) => distanciaMesas(ancla, a).compareTo(distanciaMesas(ancla, b)));
    final grupo = ordenadas.take(necesarias).toList();
    var suma = 0.0;
    for (var i = 0; i < grupo.length; i++) {
      for (var j = i + 1; j < grupo.length; j++) {
        suma += distanciaMesas(grupo[i], grupo[j]);
      }
    }
    if (suma < mejorScore) {
      mejorScore = suma;
      mejorGrupo = grupo;
    }
  }
  return mejorGrupo;
}

/// Evalúa el estado (libre / ocupada) de cada mesa del croquis para fecha y hora.
List<MesaCroquisEstado> evaluarMesasCroquis({
  required Local local,
  required String fecha,
  required String hora,
  required List<Reserva> reservasExistentes,
  List<String> recomendadasIds = const [],
}) {
  final ocupadasIds = <String>{};
  for (final r in reservasExistentes) {
    if (!r.estaCancelada && r.localId == local.id && r.fecha == fecha && r.hora == hora) {
      ocupadasIds.addAll(r.mesaIds);
    }
  }
  return local.croquisMesas
      .map((m) => MesaCroquisEstado(
            mesa: m,
            ocupada: ocupadasIds.contains(m.id),
            esRecomendada: !ocupadasIds.contains(m.id) && recomendadasIds.contains(m.id),
          ))
      .toList();
}

/// Determina si todas las mesas seleccionadas forman un grupo contiguo/cercano.
bool estanMesasJuntas(List<Mesa> seleccionadas) {
  if (seleccionadas.length <= 1) return true;
  for (final m in seleccionadas) {
    var minVecino = double.infinity;
    for (final otra in seleccionadas) {
      if (m.id == otra.id) continue;
      final d = distanciaMesas(m, otra);
      if (d < minVecino) minVecino = d;
    }
    if (minVecino > 0.52) return false;
  }
  return true;
}

({String? error, bool estanJuntas, List<Mesa> grupoSugerido}) validarSeleccionMesas({
  required Local local,
  required int personas,
  required String fecha,
  required String hora,
  required List<String> mesaIds,
  required List<Reserva> reservasExistentes,
  required String ahoraFecha,
  required String ahoraHora,
}) {
  final necesarias = mesasNecesarias(personas);
  final maxAforo = local.croquisMesas.length * 4;
  if (personas < 1) return (error: 'Debe ser al menos 1 persona.', estanJuntas: true, grupoSugerido: const []);
  if (personas > maxAforo) return (error: 'Máximo $maxAforo personas en este local.', estanJuntas: true, grupoSugerido: const []);
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(fecha) || esFechaPasada(fecha, ahoraFecha)) {
    return (error: 'Selecciona una fecha válida no pasada.', estanJuntas: true, grupoSugerido: const []);
  }
  final minHora = aMinutos(hora);
  if (minHora < 0 || minHora < aMinutos(local.horaApertura) || minHora >= aMinutos(local.horaCierre)) {
    return (error: 'Horario fuera de atención (${local.horaApertura}-${local.horaCierre}).', estanJuntas: true, grupoSugerido: const []);
  }
  if (esHoraPasada(fecha, hora, ahoraFecha, ahoraHora)) {
    return (error: 'Esa hora ya pasó para hoy.', estanJuntas: true, grupoSugerido: const []);
  }

  final estados = evaluarMesasCroquis(local: local, fecha: fecha, hora: hora, reservasExistentes: reservasExistentes);
  final libres = estados.where((e) => e.estaLibre).map((e) => e.mesa).toList();
  final sugerido = elegirGrupoMasCercano(mesasLibres: libres, necesarias: necesarias);

  if (mesaIds.length != necesarias) {
    return (error: 'Elige $necesarias mesa(s) para $personas personas.', estanJuntas: true, grupoSugerido: sugerido);
  }
  final elegidas = <Mesa>[];
  for (final id in mesaIds.toSet()) {
    final est = estados.where((e) => e.mesa.id == id).firstOrNull;
    if (est == null) return (error: 'Mesa inválida.', estanJuntas: true, grupoSugerido: sugerido);
    if (est.ocupada) return (error: '${est.mesa.nombre} ya está ocupada.', estanJuntas: true, grupoSugerido: sugerido);
    elegidas.add(est.mesa);
  }
  if (elegidas.length != necesarias) {
    return (error: 'Elige $necesarias mesas distintas.', estanJuntas: true, grupoSugerido: sugerido);
  }
  return (error: null, estanJuntas: estanMesasJuntas(elegidas), grupoSugerido: sugerido);
}

List<String> calcularHorasDisponibles({
  required String fecha,
  required int personas,
  required Local local,
  required List<Reserva> reservasExistentes,
  required String ahoraFecha,
  required String ahoraHora,
}) {
  if (esFechaPasada(fecha, ahoraFecha) || personas < 1) return const [];
  final necesarias = mesasNecesarias(personas);
  final apertura = aMinutos(local.horaApertura);
  final cierre = aMinutos(local.horaCierre);
  final disponibles = <String>[];
  for (var min = apertura; min < cierre; min += 60) {
    final hora = aHHMM(min);
    if (esHoraPasada(fecha, hora, ahoraFecha, ahoraHora)) continue;
    final libres = evaluarMesasCroquis(
      local: local, fecha: fecha, hora: hora, reservasExistentes: reservasExistentes,
    ).where((e) => e.estaLibre).length;
    if (libres >= necesarias) disponibles.add(hora);
  }
  return disponibles;
}

List<String> sugerirAlternativasCercanas({required String horaDeseada, required List<String> horasDisponibles}) {
  final obj = aMinutos(horaDeseada);
  if (obj < 0 || horasDisponibles.isEmpty) return const [];
  final ord = [...horasDisponibles]..sort((a, b) => (aMinutos(a) - obj).abs().compareTo((aMinutos(b) - obj).abs()));
  return ord.take(3).toList();
}

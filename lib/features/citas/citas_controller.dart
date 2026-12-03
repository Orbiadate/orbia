import 'package:flutter/foundation.dart';
import '../../core/api_cliente.dart';

class CitasController extends ChangeNotifier {
  bool _cargando = false;
  List<Map<String, dynamic>> _citas = [];
  Map<String, dynamic>? _horarioSugerido;
  String? _mensajeAsistente;
  String? _preguntaAclaracion;
  List<Map<String, dynamic>> _candidatosLugar = [];
  String? _ultimoServicioSolicitado;

  bool get cargando => _cargando;
  List<Map<String, dynamic>> get citas => _citas;
  Map<String, dynamic>? get horarioSugerido => _horarioSugerido;
  String? get mensajeAsistente => _mensajeAsistente;
  String? get preguntaAclaracion => _preguntaAclaracion;
  List<Map<String, dynamic>> get candidatosLugar => _candidatosLugar;

  Future<void> cargarCitas() async {
    _cargando = true;
    notifyListeners();

    final res = await ApiCliente.get('/citas');
    if (res['ok'] == true && res['citas'] is List) {
      _citas = List<Map<String, dynamic>>.from(res['citas']);
    } else {
      _citas = [];
    }
    _cargando = false;
    notifyListeners();
  }

  void limpiarEstado() {
    _citas = [];
    _horarioSugerido = null;
    _mensajeAsistente = null;
    _preguntaAclaracion = null;
    _candidatosLugar = [];
    _ultimoServicioSolicitado = null;
    _cargando = false;
    notifyListeners();
  }

  Future<void> consultarDisponibilidadBackend({
    String? lugarId,
    String? negocioId,
    String? servicio,
    String? franjaHora,
    String? franjaFecha,
  }) async {
    _cargando = true;
    _preguntaAclaracion = null;
    _candidatosLugar = [];
    notifyListeners();

    final res = await ApiCliente.consultarDisponibilidad(
      lugarId: lugarId,
      negocioId: negocioId,
      servicio: servicio,
      franjaHora: franjaHora,
      franjaFecha: franjaFecha,
    );

    _cargando = false;
    if (res['ok'] == true && res['mejor'] != null) {
      _horarioSugerido = res['mejor'] as Map<String, dynamic>?;
      _mensajeAsistente = 'Horario disponible encontrado en el lugar seleccionado.';
    } else {
      _horarioSugerido = null;
      _mensajeAsistente = 'No se encontró disponibilidad para la opción solicitada.';
    }
    notifyListeners();
  }

  Future<void> procesarSolicitudIA(String mensaje, {String? lugarId}) async {
    _cargando = true;
    _mensajeAsistente = null;
    _preguntaAclaracion = null;
    _candidatosLugar = [];
    _ultimoServicioSolicitado = mensaje;
    notifyListeners();

    final res = await ApiCliente.parsearMensajeIA(mensaje, lugarId: lugarId);
    if (res['ok'] == true && res['necesitaAclaracion'] == true) {
      _cargando = false;
      _preguntaAclaracion = res['pregunta']?.toString();
      if (res['candidatos'] is List) {
        _candidatosLugar = List<Map<String, dynamic>>.from(res['candidatos']);
      }
      notifyListeners();
      return;
    }

    if (res['ok'] == true && res['data']?['solicitud'] != null) {
      final sol = res['data']['solicitud'] as Map<String, dynamic>;
      await consultarDisponibilidadBackend(
        lugarId: sol['lugarId']?.toString() ?? lugarId,
        servicio: sol['servicio']?.toString(),
        franjaHora: sol['franjaHora']?.toString(),
        franjaFecha: sol['franjaFecha']?.toString(),
      );
    } else {
      _cargando = false;
      _mensajeAsistente = 'No pudimos procesar tu mensaje. Intenta de nuevo.';
      notifyListeners();
    }
  }

  Future<void> resolverAclaracionLugar(String lugarId) async {
    await procesarSolicitudIA(_ultimoServicioSolicitado ?? '', lugarId: lugarId);
  }

  Future<bool> confirmarCita(String usuario) async {
    if (_horarioSugerido == null) return false;

    _cargando = true;
    notifyListeners();

    final res = await ApiCliente.post('/citas', {
      'usuario': usuario,
      'horario': _horarioSugerido,
      'lugarId': _horarioSugerido?['lugarId'],
      'localId': _horarioSugerido?['localId'] ?? _horarioSugerido?['negocioId'],
    });

    _cargando = false;
    if (res['ok'] == true) {
      _horarioSugerido = null;
      _mensajeAsistente = '¡Cita confirmada exitosamente!';
      await cargarCitas();
      return true;
    }
    _mensajeAsistente = res['error']?.toString() ?? 'No se pudo confirmar la cita.';
    notifyListeners();
    return false;
  }

  Future<void> cancelarCita(String citaId) async {
    await ApiCliente.post('/citas/$citaId/cancelar', {});
    await cargarCitas();
  }
}

final citasController = CitasController();

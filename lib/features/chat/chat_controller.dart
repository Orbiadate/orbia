import 'package:flutter/foundation.dart';
import '../lugar/lugar_modelos.dart';
import '../lugar/lugar_repositorio.dart';
import '../reservas/disponibilidad_pura.dart';
import '../reservas/reservas_controller.dart';
import 'chat_modelos.dart';
import 'chat_repositorio.dart';

/// Controlador de reserva conversacional con IA (reglas duras en disponibilidad_pura.dart).
class ChatController extends ChangeNotifier {
  ChatIARepositorio _repo;
  LocalesRepositorio _localesRepo;

  ChatController({ChatIARepositorio? repo, LocalesRepositorio? localesRepo})
      : _repo = repo ?? HttpChatIARepositorio(),
        _localesRepo = localesRepo ?? SemillaLocalesRepositorio();

  final List<MensajeChat> _mensajes = [];
  BorradorReservaIA _borrador = const BorradorReservaIA();
  bool _cargando = false;
  String? _error;
  String? _ultimoMensajeFallido;
  int? _mensajesRestantes;
  int _tokensConversacion = 0;
  List<String> _opcionesHora = [];
  List<OpcionLocalIA> _opcionesLocal = [];
  List<String> _horasAlternativas = [];
  String? _ultimaPregunta;
  bool _mostrarManualSugerido = false;
  Local? _localListo;
  List<MesaCroquisEstado> _croquis = [];
  List<String> _mesasSeleccionadas = [];
  List<Mesa> _sugeridas = [];
  bool _estanJuntas = true;
  final String _convId = 'conv-${DateTime.now().millisecondsSinceEpoch}';

  List<MensajeChat> get mensajes => List.unmodifiable(_mensajes);
  BorradorReservaIA get borrador => _borrador;
  bool get cargando => _cargando;
  String? get error => _error;
  int? get mensajesRestantes => _mensajesRestantes;
  int get tokensConversacion => _tokensConversacion;
  List<String> get opcionesHora => _opcionesHora;
  List<OpcionLocalIA> get opcionesLocal => _opcionesLocal;
  List<String> get horasAlternativas => _horasAlternativas;
  bool get mostrarManualSugerido => _mostrarManualSugerido;
  Local? get localListo => _localListo;
  List<MesaCroquisEstado> get croquis => _croquis;
  List<String> get mesasSeleccionadas => _mesasSeleccionadas;
  bool get estanJuntas => _estanJuntas;
  int get necesarias => mesasNecesarias(_borrador.personas ?? 1);

  void configurarRepositorios({ChatIARepositorio? repo, LocalesRepositorio? localesRepo}) {
    if (repo != null) _repo = repo;
    if (localesRepo != null) _localesRepo = localesRepo;
  }

  void reiniciar() {
    _mensajes.clear();
    _borrador = const BorradorReservaIA();
    _cargando = false;
    _error = null;
    _ultimoMensajeFallido = null;
    _opcionesHora = [];
    _opcionesLocal = [];
    _horasAlternativas = [];
    _ultimaPregunta = null;
    _mostrarManualSugerido = false;
    _localListo = null;
    _croquis = [];
    _mesasSeleccionadas = [];
    _sugeridas = [];
    _tokensConversacion = 0;
    notifyListeners();
  }

  Future<void> enviarMensaje(String texto, {bool esReintento = false}) async {
    final limpio = texto.trim();
    if (limpio.isEmpty || _cargando) return;
    if (esReintento && _mensajes.isNotEmpty && _mensajes.last.esError) {
      _mensajes.removeLast();
    } else if (!esReintento) {
      _mensajes.add(MensajeChat(texto: limpio, esUsuario: true));
    }

    _cargando = true;
    _error = null;
    _ultimoMensajeFallido = limpio;
    _opcionesHora = [];
    _opcionesLocal = [];
    _horasAlternativas = [];
    _croquis = [];
    notifyListeners();

    final res = await _repo.interpretar(mensaje: limpio, borrador: _borrador, conversacionId: _convId);
    _cargando = false;
    _mensajesRestantes = res.mensajesRestantes ?? _mensajesRestantes;

    if (!res.ok) {
      _error = res.error ?? 'El asistente no está disponible, puedes reservar manualmente';
      if (_mensajes.isEmpty || !_mensajes.last.esError) {
        _mensajes.add(MensajeChat(texto: _error!, esUsuario: false, esError: true));
      }
      notifyListeners();
      return;
    }

    _borrador = res.borrador;
    _tokensConversacion += res.tokensUsados;
    _opcionesHora = res.opcionesHora;
    _opcionesLocal = res.opcionesLocal;

    if (res.listoParaCroquis && _borrador.localId != null) {
      _ultimaPregunta = null;
      _mostrarManualSugerido = false;
      await _prepararCroquisDesdeCore();
    } else {
      final preg = res.pregunta ?? '¿Qué más deseas ajustar?';
      final repetida = _ultimaPregunta != null && _ultimaPregunta == preg;
      _mostrarManualSugerido = repetida;
      _ultimaPregunta = preg;
      final textoBot = repetida
          ? 'Elige una de las opciones de abajo o continúa con la reserva manual.'
          : preg;
      _mensajes.add(MensajeChat(texto: textoBot, esUsuario: false));
      notifyListeners();
    }
  }

  Future<void> reintentarUltimo() async {
    if (_ultimoMensajeFallido != null) {
      await enviarMensaje(_ultimoMensajeFallido!, esReintento: true);
    }
  }

  Future<void> _prepararCroquisDesdeCore() async {
    final local = await _localesRepo.obtenerLocalPorId(_borrador.localId!);
    if (local == null) return;
    _localListo = local;
    final personas = _borrador.personas ?? 2;
    final fecha = _borrador.fecha!;
    final hora = _borrador.hora!;

    final disp = await reservasController.consultarHorarios(local: local, fecha: fecha, personas: personas);
    if (!disp.disponibles.contains(hora)) {
      _horasAlternativas = sugerirAlternativasCercanas(horaDeseada: hora, horasDisponibles: disp.disponibles);
      _croquis = [];
      _mensajes.add(MensajeChat(
        texto: _horasAlternativas.isEmpty
            ? 'No hay mesas suficientes para $personas personas el $fecha. Prueba otra fecha o reserva manualmente.'
            : 'No alcanzan mesas libres a las $hora para $personas personas. Elige una hora alternativa:',
        esUsuario: false,
      ));
      notifyListeners();
      return;
    }

    final base = evaluarMesasCroquis(local: local, fecha: fecha, hora: hora, reservasExistentes: disp.existentes);
    final libres = base.where((e) => e.estaLibre).map((e) => e.mesa).toList();
    _sugeridas = elegirGrupoMasCercano(mesasLibres: libres, necesarias: mesasNecesarias(personas));
    _croquis = evaluarMesasCroquis(
      local: local, fecha: fecha, hora: hora,
      reservasExistentes: disp.existentes, recomendadasIds: _sugeridas.map((m) => m.id).toList(),
    );
    _mesasSeleccionadas = _sugeridas.map((m) => m.id).toList();
    _evaluarCercania();
    _mensajes.add(MensajeChat(
      texto: 'Listo: ${local.nombre}, $personas personas, $fecha a las $hora. Elige o confirma tus mesas en el croquis:',
      esUsuario: false,
    ));
    notifyListeners();
  }

  void toggleMesa(String mesaId) {
    final nec = necesarias;
    if (_mesasSeleccionadas.contains(mesaId)) {
      _mesasSeleccionadas.remove(mesaId);
    } else if (_mesasSeleccionadas.length < nec) {
      _mesasSeleccionadas.add(mesaId);
    }
    _evaluarCercania();
    notifyListeners();
  }

  void usarSugeridas() {
    _mesasSeleccionadas = _sugeridas.map((m) => m.id).toList();
    _evaluarCercania();
    notifyListeners();
  }

  void _evaluarCercania() {
    if (_localListo == null) return;
    final elegidas = _mesasSeleccionadas
        .map((id) => _localListo!.croquisMesas.firstWhere((m) => m.id == id))
        .toList();
    _estanJuntas = elegidas.length < necesarias || estanMesasJuntas(elegidas);
  }
}

final chatController = ChatController();

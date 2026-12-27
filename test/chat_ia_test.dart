import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:orbia/core/temas.dart';
import 'package:orbia/features/auth/estado_sesion.dart';
import 'package:orbia/features/chat/chat_controller.dart';
import 'package:orbia/features/chat/chat_modelos.dart';
import 'package:orbia/features/chat/chat_repositorio.dart';
import 'package:orbia/features/chat/chat_view.dart';
import 'package:orbia/features/lugar/lugar_modelos.dart';
import 'package:orbia/features/lugar/lugar_repositorio.dart';
import 'package:orbia/features/reservas/reserva_modelos.dart';
import 'package:orbia/features/reservas/reservas_controller.dart';
import 'package:orbia/features/reservas/reservas_repositorio.dart';

class _FakeChatIARepo implements ChatIARepositorio {
  RespuestaChatIA Function(String mensaje, BorradorReservaIA borrador) responder;
  _FakeChatIARepo(this.responder);

  @override
  Future<RespuestaChatIA> interpretar({
    required String mensaje,
    required BorradorReservaIA borrador,
    required String conversacionId,
  }) async =>
      responder(mensaje, borrador);
}

class _FakeLocalesRepo implements LocalesRepositorio {
  final Local local;
  _FakeLocalesRepo(this.local);
  @override
  Future<List<Local>> listarLocalesPorLugar(String lugarId) async => [local];
  @override
  Future<Local?> obtenerLocalPorId(String id) async => id == local.id ? local : null;
}

class _MemoriaReservasRepo implements ReservasRepositorio {
  final List<Reserva> items;
  _MemoriaReservasRepo(this.items);
  @override
  Future<List<Reserva>> listarPorUsuario(String userId) async => items.where((r) => r.userId == userId).toList();
  @override
  Future<List<Reserva>> listarPorLocalYFecha(String localId, String fecha) async =>
      items.where((r) => r.localId == localId && r.fecha == fecha).toList();
  @override
  Future<Reserva> crearReserva(Reserva r) async { items.add(r); return r; }
  @override
  Future<Reserva> cancelarReserva(String reservaId, String userId) async =>
      items.firstWhere((r) => r.id == reservaId);
}

void main() {
  final localPrueba = Local(
    id: 'loc-tsf-1',
    lugarId: 'terraza-san-fernando',
    nombre: 'Terraza Grill',
    categoria: const Categoria(id: 'comida', nombre: 'Comida'),
    descripcion: 'Parrilla',
    horario: '18:00 - 21:00',
    horaApertura: '18:00',
    horaCierre: '21:00',
    croquisMesas: const [
      Mesa(id: 'M1', nombre: 'Mesa 1', x: 0.2, y: 0.3),
      Mesa(id: 'M2', nombre: 'Mesa 2', x: 0.5, y: 0.3),
    ],
    aforo: 8,
    mesas: 2,
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await estadoSesion.iniciarSesion('ana@mail.com', '123456');
  });

  test('Fase 5: frase completa (>4 personas) abre croquis sin confirmar reserva sola', () async {
    reservasController.configurarRepositorio(_MemoriaReservasRepo([]));
    final ctrl = ChatController(
      repo: _FakeChatIARepo((_, b) => const RespuestaChatIA(
            ok: true,
            borrador: BorradorReservaIA(
              lugarId: 'terraza-san-fernando', localId: 'loc-tsf-1', personas: 6, fecha: '2027-06-15', hora: '20:00',
            ),
            listoParaCroquis: true,
            tokensUsados: 110,
            mensajesRestantes: 19,
          )),
      localesRepo: _FakeLocalesRepo(localPrueba),
    );

    await ctrl.enviarMensaje('Mesa para 6 el 15 de junio a las 8pm en Terraza Grill');
    expect(ctrl.necesarias, 2);
    expect(ctrl.croquis.length, 2);
    expect(ctrl.mesasSeleccionadas.length, 2);
    expect(ctrl.tokensConversacion, 110);
    expect(ctrl.mensajesRestantes, 19);
    // La IA nunca confirma la reserva por su cuenta
    expect(reservasController.reservas, isEmpty);
  });

  test('Fase 5: dato faltante y hora ambigua muestran pregunta y opciones', () async {
    final ctrl = ChatController(
      repo: _FakeChatIARepo((_, b) => const RespuestaChatIA(
            ok: true,
            borrador: BorradorReservaIA(lugarId: 'terraza-san-fernando', localId: 'loc-tsf-1', personas: 4),
            pregunta: '¿A qué hora prefieres: 08:00 o 20:00?',
            opcionesHora: ['08:00', '20:00'],
          )),
      localesRepo: _FakeLocalesRepo(localPrueba),
    );

    await ctrl.enviarMensaje('Mesa para 4 a las 8');
    expect(ctrl.croquis, isEmpty);
    expect(ctrl.opcionesHora, ['08:00', '20:00']);
    expect(ctrl.mensajes.last.texto, contains('08:00'));
  });

  test('Fase 5: sin mesas disponibles ofrece alternativas desde disponibilidad_pura.dart', () async {
    final ocupada = const Reserva(
      id: 'r1', userId: 'otro', localId: 'loc-tsf-1', localNombre: 'Terraza Grill',
      lugarId: 'terraza-san-fernando', lugarNombre: 'TSF', personas: 6,
      fecha: '2027-06-15', hora: '20:00', mesaIds: ['M1', 'M2'], mesaAsignada: 'M1, M2', estado: 'confirmada',
    );
    reservasController.configurarRepositorio(_MemoriaReservasRepo([ocupada]));

    final ctrl = ChatController(
      repo: _FakeChatIARepo((_, b) => const RespuestaChatIA(
            ok: true,
            borrador: BorradorReservaIA(
              lugarId: 'terraza-san-fernando', localId: 'loc-tsf-1', personas: 6, fecha: '2027-06-15', hora: '20:00',
            ),
            listoParaCroquis: true,
          )),
      localesRepo: _FakeLocalesRepo(localPrueba),
    );

    await ctrl.enviarMensaje('Mesa para 6 a las 8pm');
    expect(ctrl.croquis, isEmpty);
    expect(ctrl.horasAlternativas, isNotEmpty);
    expect(ctrl.horasAlternativas.contains('19:00'), true);
  });

  test('Fase 5: falla de IA muestra error y conserva borrador para modo manual', () async {
    final ctrl = ChatController(
      repo: _FakeChatIARepo((_, borrador) => RespuestaChatIA(
            ok: false,
            borrador: borrador,
            error: 'La IA tardó demasiado en responder.',
          )),
      localesRepo: _FakeLocalesRepo(localPrueba),
    );

    await ctrl.enviarMensaje('Hola');
    expect(ctrl.error, contains('tardó'));
    expect(ctrl.mensajes.last.esError, true);
    await ctrl.reintentarUltimo();
    expect(ctrl.mensajes.where((m) => m.esError).length, 1);
  });

  testWidgets('Fase 5 UI: ChatView muestra bienvenida y botón visible de Reservar manualmente', (tester) async {
    chatController.reiniciar();
    await tester.pumpWidget(MaterialApp(theme: AppTemas.temaOscuro, home: const ChatView()));
    await tester.pumpAndSettle();
    expect(find.text('Reservar manualmente'), findsOneWidget);
    expect(find.textContaining('Reserva tu mesa con IA'), findsOneWidget);
  });

  test('Fase 5 bucle: conversación de 3 turnos conserva datos, muestra opcionesLocal y no repite pregunta', () async {
    final ctrl = ChatController(
      repo: _FakeChatIARepo((_, prev) => RespuestaChatIA(
            ok: true,
            borrador: BorradorReservaIA(
              lugarId: 'terraza-san-fernando',
              personas: prev.personas ?? 6,
              fecha: prev.fecha ?? '2027-06-15',
              hora: prev.hora ?? '20:00',
            ),
            pregunta: '¿En qué local de Terraza de San Fernando prefieres reservar?',
            opcionesLocal: const [
              OpcionLocalIA(id: 'loc-tsf-1', nombre: 'Terraza de San Fernando · Cocina Central'),
              OpcionLocalIA(id: 'loc-tsf-2', nombre: 'Café Jardín San Fernando'),
            ],
          )),
      localesRepo: _FakeLocalesRepo(localPrueba),
    );
    await ctrl.enviarMensaje('Mesa para 6 mañana a las 8pm en la Terraza');
    expect(ctrl.opcionesLocal.length, 2);
    expect(ctrl.mostrarManualSugerido, false);
    await ctrl.enviarMensaje('la terraza');
    expect(ctrl.mostrarManualSugerido, true);
    expect(ctrl.mensajes.last.texto, contains('reserva manual'));
    await ctrl.enviarMensaje('terraza sanfernando');
    expect(ctrl.borrador.personas, 6);
    expect(ctrl.borrador.hora, '20:00');
  });
}

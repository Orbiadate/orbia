import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:orbia/features/auth/auth_repositorio.dart';
import 'package:orbia/features/auth/estado_sesion.dart';
import 'package:orbia/features/lugar/lugar_modelos.dart';
import 'package:orbia/features/reservas/disponibilidad_pura.dart';
import 'package:orbia/features/reservas/reserva_modelos.dart';
import 'package:orbia/features/reservas/reservas.dart';
import 'package:orbia/features/reservas/reservas_controller.dart';

class _FakeAuthRepositorio implements AuthRepositorio {
  UsuarioAuth? _sesion;

  @override
  Future<AuthResultado> iniciarSesion({required String correo, required String contrasena}) async {
    _sesion = UsuarioAuth(id: 'usr-a', nombre: 'Ana', correo: correo);
    return AuthResultado(ok: true, usuario: _sesion, token: 'tok');
  }

  @override
  Future<AuthResultado> registrar({
    required String nombre, required String correo, required String contrasena, required String confirmacion,
  }) async {
    _sesion = UsuarioAuth(id: 'usr-nuevo', nombre: nombre, correo: correo);
    return AuthResultado(ok: true, usuario: _sesion, token: 'tok2');
  }

  @override
  Future<UsuarioAuth?> restaurarSesion() async => _sesion;

  @override
  Future<void> cerrarSesion() async => _sesion = null;
}

void main() {
  final localCroquis = Local(
    id: 'loc-1', lugarId: 'tsf', nombre: 'Terraza Croquis',
    categoria: const Categoria(id: 'comida', nombre: 'Comida'),
    descripcion: 'Desc', horario: '13:00 - 16:00', horaApertura: '13:00', horaCierre: '16:00',
    croquisMesas: const [
      Mesa(id: 'M1', nombre: 'Mesa 1', x: 0.15, y: 0.25),
      Mesa(id: 'M2', nombre: 'Mesa 2', x: 0.40, y: 0.25),
      Mesa(id: 'M3', nombre: 'Mesa 3', x: 0.85, y: 0.25),
      Mesa(id: 'M4', nombre: 'Mesa 4', x: 0.85, y: 0.85),
    ],
    aforo: 16, mesas: 4,
  );

  test('Pureza croquis: mesasNecesarias, mesa ocupada, grupo cercano, separadas, doble reserva y alternativas', () {
    // 4 personas = 1 mesa, 5 = 2, 8 = 2, 9 = 3
    expect(mesasNecesarias(4), 1);
    expect(mesasNecesarias(5), 2);
    expect(mesasNecesarias(8), 2);
    expect(mesasNecesarias(9), 3);

    final ocupada = const Reserva(
      id: 'r1', userId: 'usr-a', localId: 'loc-1', localNombre: 'Terraza', lugarId: 'tsf',
      lugarNombre: 'TSF', personas: 4, fecha: '2027-06-15', hora: '14:00',
      mesaIds: ['M3'], mesaAsignada: 'Mesa 3', estado: 'confirmada',
    );

    // Mesa ocupada vs libre
    final estados = evaluarMesasCroquis(local: localCroquis, fecha: '2027-06-15', hora: '14:00', reservasExistentes: [ocupada]);
    expect(estados.firstWhere((e) => e.mesa.id == 'M3').ocupada, true);
    expect(estados.firstWhere((e) => e.mesa.id == 'M1').estaLibre, true);

    // Grupo más cercano de 2 mesas libres -> M1 y M2 (distancia 0.25 vs M2-M4 > 0.7)
    final libres = estados.where((e) => e.estaLibre).map((e) => e.mesa).toList();
    final grupo = elegirGrupoMasCercano(mesasLibres: libres, necesarias: 2);
    expect(grupo.map((m) => m.id).toList(), ['M1', 'M2']);

    // Selección separada (M1 y M4) marcada como no junta
    final selSeparada = validarSeleccionMesas(
      local: localCroquis, personas: 6, fecha: '2027-06-15', hora: '14:00',
      mesaIds: ['M1', 'M4'], reservasExistentes: [ocupada], ahoraFecha: '2026-12-17', ahoraHora: '10:00',
    );
    expect(selSeparada.error, isNull);
    expect(selSeparada.estanJuntas, false);
    expect(selSeparada.grupoSugerido.map((m) => m.id).toList(), ['M1', 'M2']);

    // Doble reserva de M3 es rechazada
    final doble = validarSeleccionMesas(
      local: localCroquis, personas: 2, fecha: '2027-06-15', hora: '14:00',
      mesaIds: ['M3'], reservasExistentes: [ocupada], ahoraFecha: '2026-12-17', ahoraHora: '10:00',
    );
    expect(doble.error, isNotNull);

    // Sin mesas suficientes para 14 personas (4 mesas) a las 14:00 porque M3 está ocupada -> ofrece alternativas (13:00, 15:00)
    final libres14 = calcularHorasDisponibles(
      fecha: '2027-06-15', personas: 14, local: localCroquis,
      reservasExistentes: [ocupada], ahoraFecha: '2026-12-17', ahoraHora: '10:00',
    );
    expect(libres14, ['13:00', '15:00']);
    expect(sugerirAlternativasCercanas(horaDeseada: '14:00', horasDisponibles: libres14), ['13:00', '15:00']);
  });

  testWidgets('Fase 4 croquis: cuenta nueva no ve reservas ajenas y doble reserva en controller falla', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    estadoSesion.configurarRepositorio(_FakeAuthRepositorio());
    await estadoSesion.iniciarSesion('ana@colima.app', 'Password123');

    final res1 = await reservasController.confirmarReserva(
      local: localCroquis, lugarNombre: 'TSF', personas: 6, fecha: '2027-06-15', hora: '13:00', mesaIds: ['M1', 'M2'],
    );
    expect(res1.ok, true);
    expect(reservasController.reservas.first.mesaIds, ['M1', 'M2']);

    final resDoble = await reservasController.confirmarReserva(
      local: localCroquis, lugarNombre: 'TSF', personas: 4, fecha: '2027-06-15', hora: '13:00', mesaIds: ['M2'],
    );
    expect(resDoble.ok, false);

    await estadoSesion.registrar(
      nombre: 'Cuenta Nueva', correo: 'nueva@colima.app', contrasena: 'Password123', confirmacion: 'Password123',
    );
    await tester.pumpWidget(const MaterialApp(home: ReservasView()));
    await tester.pump();
    expect(reservasController.reservas, isEmpty);
    expect(find.text('Aún no tienes reservas'), findsOneWidget);
  });
}

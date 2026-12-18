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
  const localPrueba = Local(
    id: 'loc-1', lugarId: 'tsf', nombre: 'Terraza Prueba',
    categoria: Categoria(id: 'comida', nombre: 'Comida'),
    descripcion: 'Desc', horario: '13:00 - 16:00',
    horaApertura: '13:00', horaCierre: '16:00',
    capacidadesMesas: [2, 4, 8], aforo: 14, mesas: 3,
  );

  test('Pureza mesas: libre, ocupada, capacidad insuficiente, recomendada y doble reserva', () {
    final ocupada = const Reserva(
      id: 'r1', userId: 'usr-a', localId: 'loc-1', localNombre: 'Terraza',
      lugarId: 'tsf', lugarNombre: 'TSF', personas: 4, fecha: '2027-06-15',
      hora: '14:00', mesaId: 'mesa-2', mesaAsignada: 'Mesa 2 (4p)', estado: 'confirmada',
    );

    final mesas = evaluarMesasParaHorario(
      local: localPrueba, personas: 3, fecha: '2027-06-15', hora: '14:00', reservasExistentes: [ocupada],
    );

    // Mesa 1 (2p): capacidad insuficiente para 3 personas
    expect(mesas[0].estado, EstadoMesa.capacidadInsuficiente);
    // Mesa 2 (4p): ocupada
    expect(mesas[1].estado, EstadoMesa.ocupada);
    // Mesa 3 (8p): libre y es la recomendada porque la de 4p está ocupada
    expect(mesas[2].estado, EstadoMesa.disponible);
    expect(mesas[2].esRecomendada, true);

    // Recomendada correcta cuando todas están libres (3 personas -> Mesa 2 de 4p)
    final todasLibres = evaluarMesasParaHorario(
      local: localPrueba, personas: 3, fecha: '2027-06-15', hora: '15:00', reservasExistentes: [ocupada],
    );
    expect(todasLibres[1].esRecomendada, true);
    expect(todasLibres[2].esRecomendada, false);

    // Doble reserva de la misma mesa es rechazada
    final errDoble = validarReservaConMesa(
      personas: 3, fecha: '2027-06-15', hora: '14:00', mesaId: 'mesa-2',
      local: localPrueba, reservasExistentes: [ocupada],
      ahoraFecha: '2026-12-17', ahoraHora: '10:00',
    );
    expect(errDoble, isNotNull);
  });

  testWidgets('Fase 4: cuenta nueva NO muestra reservas ajenas y doble reserva en controller falla', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    estadoSesion.configurarRepositorio(_FakeAuthRepositorio());
    await estadoSesion.iniciarSesion('ana@colima.app', 'Password123');

    final res1 = await reservasController.confirmarReserva(
      local: localPrueba, lugarNombre: 'TSF', personas: 2, fecha: '2027-06-15', hora: '13:00', mesaId: 'mesa-1',
    );
    expect(res1.ok, true);
    expect(reservasController.reservas.first.mesaId, 'mesa-1');

    // Doble reserva de mesa-1 a la misma hora debe rechazarse
    final resDoble = await reservasController.confirmarReserva(
      local: localPrueba, lugarNombre: 'TSF', personas: 2, fecha: '2027-06-15', hora: '13:00', mesaId: 'mesa-1',
    );
    expect(resDoble.ok, false);

    // Cuenta nueva no ve la reserva anterior
    await estadoSesion.registrar(
      nombre: 'Cuenta Nueva', correo: 'nueva@colima.app',
      contrasena: 'Password123', confirmacion: 'Password123',
    );
    await tester.pumpWidget(const MaterialApp(home: ReservasView()));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    expect(reservasController.reservas, isEmpty);
    expect(find.text('Aún no tienes reservas'), findsOneWidget);
  });
}

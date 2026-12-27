import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbia/core/temas.dart';
import 'package:orbia/features/lugar/lugar_modelos.dart';
import 'package:orbia/features/reservas/disponibilidad_pura.dart';
import 'package:orbia/features/reservas/reserva_modelos.dart';
import 'package:orbia/features/reservas/reservas.dart';
import 'package:orbia/features/reservas/reservas_controller.dart';
import 'package:orbia/features/reservas/reservas_pura.dart';
import 'package:orbia/features/reservas/reservas_repositorio.dart';

Reserva _r({
  required String id,
  String userId = 'usr-a',
  required String fecha,
  required String hora,
  String estado = 'confirmada',
  List<String> mesaIds = const ['M1'],
}) =>
    Reserva(
      id: id,
      userId: userId,
      localId: 'loc-1',
      localNombre: 'Terraza Grill',
      lugarId: 'tsf',
      lugarNombre: 'Terraza de San Fernando',
      personas: 4,
      fecha: fecha,
      hora: hora,
      mesaIds: mesaIds,
      mesaAsignada: mesaIds.join(', '),
      estado: estado,
    );

void main() {
  final local = Local(
    id: 'loc-1',
    lugarId: 'tsf',
    nombre: 'Terraza Grill',
    categoria: const Categoria(id: 'comida', nombre: 'Comida'),
    descripcion: 'Parrilla',
    horario: '13:00 - 22:00',
    horaApertura: '13:00',
    horaCierre: '22:00',
    croquisMesas: const [
      Mesa(id: 'M1', nombre: 'Mesa 1', x: 0.2, y: 0.3),
      Mesa(id: 'M2', nombre: 'Mesa 2', x: 0.5, y: 0.3),
    ],
    aforo: 8,
    mesas: 2,
  );

  test('Fase 6 pureza: America/Mexico_City, separación Próximas/Pasadas y ordenamiento', () {
    final mc = ahoraMexicoCity(DateTime.utc(2026, 12, 27, 3, 0)); // 2026-12-26 21:00 MC
    expect(mc.fecha, '2026-12-26');
    expect(mc.hora, '21:00');

    final lista = [
      _r(id: 'p-lejos', fecha: '2026-12-30', hora: '20:00'),
      _r(id: 'p-cerca', fecha: '2026-12-27', hora: '19:00'),
      _r(id: 'pas-antigua', fecha: '2026-12-20', hora: '14:00'),
      _r(id: 'pas-reciente', fecha: '2026-12-26', hora: '18:00'),
      _r(id: 'cancelada-futura', fecha: '2026-12-29', hora: '21:00', estado: 'cancelada'),
    ];

    final sep = separarYOrdenarReservas(lista, ahoraFecha: mc.fecha, ahoraHora: mc.hora);
    expect(sep.proximas.map((r) => r.id).toList(), ['p-cerca', 'p-lejos']);
    expect(sep.pasadas.map((r) => r.id).toList(), ['cancelada-futura', 'pas-reciente', 'pas-antigua']);
  });

  test('Fase 6 pureza: regla de cancelación (usuario, confirmada y futura)', () {
    final futuraA = _r(id: '1', userId: 'usr-a', fecha: '2027-06-15', hora: '20:00');
    final pasadaA = _r(id: '2', userId: 'usr-a', fecha: '2026-12-20', hora: '14:00');
    final canceladaA = _r(id: '3', userId: 'usr-a', fecha: '2027-06-15', hora: '20:00', estado: 'cancelada');

    expect(puedeCancelarReserva(reserva: futuraA, userId: 'usr-a', ahoraFecha: '2026-12-26', ahoraHora: '21:00'), true);
    expect(puedeCancelarReserva(reserva: futuraA, userId: 'usr-b', ahoraFecha: '2026-12-26', ahoraHora: '21:00'), false);
    expect(puedeCancelarReserva(reserva: pasadaA, userId: 'usr-a', ahoraFecha: '2026-12-26', ahoraHora: '21:00'), false);
    expect(puedeCancelarReserva(reserva: canceladaA, userId: 'usr-a', ahoraFecha: '2026-12-26', ahoraHora: '21:00'), false);
  });

  test('Fase 6 aislamiento y liberación: mesa de A ocupada para B; al cancelar queda libre', () async {
    final repo = LocalReservasRepositorio();
    final ctrl = ReservasController(repositorio: repo);

    // Usuario A reserva M1
    ctrl.establecerUsuario('usr-a');
    final resA = await ctrl.confirmarReserva(
      local: local, lugarNombre: 'Terraza de San Fernando', personas: 2,
      fecha: '2027-06-15', hora: '20:00', mesaIds: ['M1'],
      ahora: DateTime(2026, 12, 26, 21, 0),
    );
    expect(resA.ok, true);

    // Usuario B ve Mis reservas vacía, pero M1 aparece ocupada para B
    ctrl.establecerUsuario('usr-b');
    await ctrl.cargarReservas();
    expect(ctrl.reservas, isEmpty);
    final consB = await ctrl.consultarHorarios(
      local: local, fecha: '2027-06-15', personas: 2, ahora: DateTime(2026, 12, 26, 21, 0),
    );
    final croquisB = evaluarMesasCroquis(
      local: local, fecha: '2027-06-15', hora: '20:00', reservasExistentes: consB.existentes,
    );
    expect(croquisB.firstWhere((m) => m.mesa.id == 'M1').ocupada, true);

    // B no puede cancelar la reserva de A
    final falloB = await ctrl.cancelarReserva(resA.reserva!.id, ahora: DateTime(2026, 12, 26, 21, 0));
    expect(falloB.ok, false);

    // A cancela su reserva -> pasa a cancelada en Pasadas y M1 queda libre para B
    ctrl.establecerUsuario('usr-a');
    await ctrl.cargarReservas();
    final okA = await ctrl.cancelarReserva(resA.reserva!.id, ahora: DateTime(2026, 12, 26, 21, 0));
    expect(okA.ok, true);
    expect(ctrl.reservas.first.estaCancelada, true);

    final consB2 = await ctrl.consultarHorarios(
      local: local, fecha: '2027-06-15', personas: 2, ahora: DateTime(2026, 12, 26, 21, 0),
    );
    final croquisB2 = evaluarMesasCroquis(
      local: local, fecha: '2027-06-15', hora: '20:00', reservasExistentes: consB2.existentes,
    );
    expect(croquisB2.firstWhere((m) => m.mesa.id == 'M1').estaLibre, true);
  });

  testWidgets('Fase 6 UI: pestañas Próximas/Pasadas y detalle completo de reserva', (tester) async {
    final repo = LocalReservasRepositorio();
    await repo.crearReserva(_r(id: 'r-prox', fecha: '2027-06-15', hora: '20:00'));
    reservasController.configurarRepositorio(repo);
    reservasController.establecerUsuario('usr-a');

    await tester.pumpWidget(MaterialApp(theme: AppTemas.temaOscuro, home: const ReservasView()));
    await tester.pumpAndSettle();

    expect(find.text('Próximas'), findsOneWidget);
    expect(find.text('Pasadas'), findsOneWidget);
    expect(find.text('Terraza Grill'), findsOneWidget);

    await tester.tap(find.text('Terraza Grill'));
    await tester.pumpAndSettle();
    expect(find.text('Terraza de San Fernando'), findsWidgets);
    expect(find.text('Mesa 1'), findsOneWidget);
  });
}

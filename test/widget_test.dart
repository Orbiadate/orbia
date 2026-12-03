import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbia/main.dart';
import 'package:orbia/features/auth/estado_sesion.dart';
import 'package:orbia/features/citas/citas.dart';
import 'package:orbia/features/citas/citas_controller.dart';

void main() {
  testWidgets('Sin sesion, la app muestra la pantalla de Iniciar Sesion', (WidgetTester tester) async {
    estadoSesion.cerrarSesion();
    await tester.pumpWidget(const OrbiaApp());
    await tester.pumpAndSettle();

    expect(find.text('Iniciar Sesión'), findsWidgets);
    expect(find.text('Correo Electrónico'), findsOneWidget);
    expect(find.text('Contraseña'), findsOneWidget);
    expect(find.text('Ingresar'), findsOneWidget);
  });

  testWidgets('Cuenta nueva sin citas muestra estado vacio y cerrarSesion limpia estado', (WidgetTester tester) async {
    citasController.limpiarEstado();
    await tester.pumpWidget(const MaterialApp(home: CitasView()));
    await tester.pumpAndSettle();

    expect(find.text('Aún no tienes citas'), findsOneWidget);
    expect(find.text('Cita #1 — Barbería'), findsNothing);

    estadoSesion.cerrarSesion();
    expect(citasController.citas, isEmpty);
  });
}

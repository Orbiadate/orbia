import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:orbia/main.dart';
import 'package:orbia/features/auth/auth_repositorio.dart';
import 'package:orbia/features/auth/estado_sesion.dart';
import 'package:orbia/features/lugar/lugar_controller.dart';
import 'package:orbia/features/reservas/reservas_controller.dart';

class _FakeAuthRepositorio implements AuthRepositorio {
  UsuarioAuth? _sesion;

  @override
  Future<AuthResultado> iniciarSesion({required String correo, required String contrasena}) async {
    _sesion = UsuarioAuth(id: 'usr-1', nombre: 'Ana Colima', correo: correo);
    return AuthResultado(ok: true, usuario: _sesion, token: 'tok');
  }

  @override
  Future<AuthResultado> registrar({
    required String nombre,
    required String correo,
    required String contrasena,
    required String confirmacion,
  }) async {
    _sesion = UsuarioAuth(id: 'usr-2', nombre: nombre, correo: correo);
    return AuthResultado(ok: true, usuario: _sesion, token: 'tok2');
  }

  @override
  Future<UsuarioAuth?> restaurarSesion() async => _sesion;

  @override
  Future<void> cerrarSesion() async {
    _sesion = null;
  }
}

void main() {
  testWidgets('Fase 3 Descubrir: selector de lugar, filtro por categoria, buscador y estado vacio', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    estadoSesion.configurarRepositorio(_FakeAuthRepositorio());
    await estadoSesion.iniciarSesion('ana@colima.app', 'Password123');

    await tester.pumpWidget(const OrbiaApp());
    await tester.pumpAndSettle();

    expect(find.text('ORBIA · Inicio'), findsOneWidget);
    expect(reservasController.reservas, isEmpty);
    expect(lugarController.lugares.length, greaterThanOrEqualTo(3));
    expect(find.text('Terraza de San Fernando · Cocina Central'), findsOneWidget);

    lugarController.seleccionarCategoria('Barbería');
    await tester.pumpAndSettle();
    expect(find.text('El Filo Barber Club'), findsOneWidget);
    expect(find.text('Terraza de San Fernando · Cocina Central'), findsNothing);

    lugarController.actualizarBusqueda('NoExisteEsteLocal');
    await tester.pumpAndSettle();
    expect(find.text('No hay locales en esta categoría'), findsOneWidget);
  });
}

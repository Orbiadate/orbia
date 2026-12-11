import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:orbia/main.dart';
import 'package:orbia/features/auth/auth_repositorio.dart';
import 'package:orbia/features/auth/estado_sesion.dart';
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
  testWidgets('Fase 2 Auth: sin sesion va a login; con sesion abre en Inicio y cuenta nueva sin reservas', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final fakeRepo = _FakeAuthRepositorio();
    estadoSesion.configurarRepositorio(fakeRepo);
    await estadoSesion.cerrarSesion();

    await tester.pumpWidget(const OrbiaApp());
    await tester.pumpAndSettle();

    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Ingresar'), findsOneWidget);

    await estadoSesion.registrar(
      nombre: 'Nuevo Usuario',
      correo: 'nuevo@colima.app',
      contrasena: 'Password123',
      confirmacion: 'Password123',
    );
    await tester.pumpAndSettle();

    expect(find.text('ORBIA · Inicio'), findsOneWidget);
    expect(reservasController.reservas, isEmpty);

    await estadoSesion.cerrarSesion();
    await tester.pumpAndSettle();
    expect(find.text('Iniciar sesión'), findsOneWidget);
  });
}

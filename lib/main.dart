import 'package:flutter/material.dart';
import 'core/temas.dart';
import 'core/rutas.dart';
import 'features/auth/estado_sesion.dart';

/// Punto de Entrada Principal de ORBIA.
/// Restaura la sesión persistente, aplica el tema centralizado y registra el router.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await estadoSesion.restaurarSesion();
  runApp(const OrbiaApp());
}

class OrbiaApp extends StatelessWidget {
  const OrbiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'ORBIA',
      debugShowCheckedModeBanner: false,
      theme: AppTemas.temaOscuro,
      routerConfig: AppRutas.router,
    );
  }
}

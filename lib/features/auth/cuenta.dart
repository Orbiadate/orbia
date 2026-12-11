import 'package:flutter/material.dart';
import '../../core/temas.dart';
import '../../core/widgets/orbia_estado_vacio.dart';

/// Pestaña Cuenta (Fase 1: estado vacío base).
class CuentaView extends StatelessWidget {
  const CuentaView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cuenta')),
      body: const Padding(
        padding: EdgeInsets.all(AppTemas.espaciadoMd),
        child: OrbiaEstadoVacio(
          icono: Icons.person_outline,
          titulo: 'Tu perfil de ORBIA',
          descripcion: 'En la siguiente fase podrás iniciar sesión, crear tu cuenta y ver tus datos.',
        ),
      ),
    );
  }
}

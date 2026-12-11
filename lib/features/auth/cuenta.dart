import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/temas.dart';
import '../../core/widgets/orbia_boton.dart';
import '../../core/widgets/orbia_tarjeta.dart';
import 'estado_sesion.dart';

/// Pantalla de Cuenta del usuario autenticado (Fase 2).
class CuentaView extends StatelessWidget {
  const CuentaView({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Cuenta')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: AnimatedBuilder(
            animation: estadoSesion,
            builder: (context, _) {
              final nombre = estadoSesion.nombreUsuario;
              final correo = estadoSesion.correoUsuario;
              final inicial = nombre.isNotEmpty ? nombre[0].toUpperCase() : 'U';

              return ListView(
                padding: const EdgeInsets.all(AppTemas.espaciadoMd),
                children: [
                  OrbiaTarjeta(
                    padding: const EdgeInsets.all(AppTemas.espaciadoLg),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: AppTemas.primario,
                          child: Text(
                            inicial,
                            style: tema.textTheme.titleLarge,
                          ),
                        ),
                        const SizedBox(width: AppTemas.espaciadoMd),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(nombre, style: tema.textTheme.titleMedium),
                              const SizedBox(height: 4),
                              Text(
                                correo.isNotEmpty ? correo : 'Sin correo registrado',
                                style: tema.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTemas.espaciadoMd),
                  OrbiaTarjeta(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.verified_user_outlined, color: AppTemas.exito),
                      title: Text('Sesión activa', style: tema.textTheme.titleSmall),
                      subtitle: Text('Tus reservas están aisladas por tu cuenta', style: tema.textTheme.bodyMedium),
                    ),
                  ),
                  const SizedBox(height: AppTemas.espaciadoLg),
                  OrbiaBoton(
                    texto: 'Cerrar sesión',
                    icono: Icons.logout,
                    variante: OrbiaBotonVariante.peligro,
                    onPressed: () async {
                      await estadoSesion.cerrarSesion();
                      if (context.mounted) context.go('/login');
                    },
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

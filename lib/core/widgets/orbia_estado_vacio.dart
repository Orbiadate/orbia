import 'package:flutter/material.dart';
import '../temas.dart';
import 'orbia_tarjeta.dart';

/// Estado vacío genérico reutilizable para listas o pestañas sin contenido.
class OrbiaEstadoVacio extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String descripcion;
  final Widget? accion;

  const OrbiaEstadoVacio({
    super.key,
    required this.icono,
    required this.titulo,
    required this.descripcion,
    this.accion,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: OrbiaTarjeta(
          padding: const EdgeInsets.all(AppTemas.espaciadoLg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icono, size: 44, color: AppTemas.acento),
              const SizedBox(height: AppTemas.espaciadoMd),
              Text(titulo, style: tema.textTheme.titleMedium, textAlign: TextAlign.center),
              const SizedBox(height: AppTemas.espaciadoXs),
              Text(descripcion, style: tema.textTheme.bodyMedium, textAlign: TextAlign.center),
              if (accion != null) ...[
                const SizedBox(height: AppTemas.espaciadoMd),
                accion!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

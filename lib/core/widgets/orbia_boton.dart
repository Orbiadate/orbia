import 'package:flutter/material.dart';
import '../temas.dart';

enum OrbiaBotonVariante { primario, secundario, peligro }

/// Botón reutilizable de ORBIA con variantes visuales centralizadas en AppTemas.
class OrbiaBoton extends StatelessWidget {
  final String texto;
  final VoidCallback? onPressed;
  final IconData? icono;
  final bool cargando;
  final OrbiaBotonVariante variante;

  const OrbiaBoton({
    super.key,
    required this.texto,
    this.onPressed,
    this.icono,
    this.cargando = false,
    this.variante = OrbiaBotonVariante.primario,
  });

  @override
  Widget build(BuildContext context) {
    final contenido = cargando
        ? const SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: AppTemas.textoClaro),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icono != null) ...[
                Icon(icono, size: 18),
                const SizedBox(width: AppTemas.espaciadoSm),
              ],
              Text(texto),
            ],
          );

    if (variante == OrbiaBotonVariante.secundario) {
      return OutlinedButton(onPressed: cargando ? null : onPressed, child: contenido);
    }
    if (variante == OrbiaBotonVariante.peligro) {
      return OutlinedButton(
        onPressed: cargando ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppTemas.error,
          side: const BorderSide(color: AppTemas.error),
        ),
        child: contenido,
      );
    }
    return ElevatedButton(onPressed: cargando ? null : onPressed, child: contenido);
  }
}

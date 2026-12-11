import 'package:flutter/material.dart';
import '../temas.dart';

/// Tarjeta genérica reutilizable con borde sutil y soporte opcional de tap.
class OrbiaTarjeta extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final bool resaltada;

  const OrbiaTarjeta({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.resaltada = false,
  });

  @override
  Widget build(BuildContext context) {
    final contenido = Padding(
      padding: padding ?? const EdgeInsets.all(AppTemas.espaciadoMd),
      child: child,
    );

    return Card(
      shape: resaltada
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTemas.radioLg),
              side: const BorderSide(color: AppTemas.primario, width: 1.5),
            )
          : null,
      child: onTap != null
          ? InkWell(
              borderRadius: BorderRadius.circular(AppTemas.radioLg),
              onTap: onTap,
              child: contenido,
            )
          : contenido,
    );
  }
}

import 'package:flutter/material.dart';
import '../temas.dart';
import 'orbia_tarjeta.dart';

/// Skeleton genérico de carga para tarjetas de lugares, locales y reservas.
class OrbiaSkeleton extends StatelessWidget {
  final double altura;
  final double? ancho;

  const OrbiaSkeleton({super.key, this.altura = 16, this.ancho});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: altura,
      width: ancho,
      decoration: BoxDecoration(
        color: AppTemas.superficieAlt,
        borderRadius: BorderRadius.circular(AppTemas.radioSm),
      ),
    );
  }
}

class OrbiaTarjetaSkeleton extends StatelessWidget {
  const OrbiaTarjetaSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const OrbiaTarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OrbiaSkeleton(altura: 18, ancho: 180),
          SizedBox(height: AppTemas.espaciadoSm),
          OrbiaSkeleton(altura: 14, ancho: 120),
          SizedBox(height: AppTemas.espaciadoMd),
          OrbiaSkeleton(altura: 12),
        ],
      ),
    );
  }
}

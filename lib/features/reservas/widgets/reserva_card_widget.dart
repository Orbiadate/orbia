import 'package:flutter/material.dart';
import '../../../core/temas.dart';
import '../../../core/widgets/orbia_boton.dart';
import '../../../core/widgets/orbia_tarjeta.dart';
import '../reserva_modelos.dart';

/// Tarjeta de una reserva del usuario con acceso al detalle y cancelación condicional.
class ReservaCardWidget extends StatelessWidget {
  final Reserva reserva;
  final bool puedeCancelar;
  final VoidCallback onVerDetalle;
  final VoidCallback onCancelar;

  const ReservaCardWidget({
    super.key,
    required this.reserva,
    required this.puedeCancelar,
    required this.onVerDetalle,
    required this.onCancelar,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cancelada = reserva.estaCancelada;

    return OrbiaTarjeta(
      onTap: onVerDetalle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(reserva.localNombre, style: tema.textTheme.titleMedium)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppTemas.espaciadoSm, vertical: 4),
                decoration: BoxDecoration(
                  color: cancelada ? AppTemas.errorFondo : AppTemas.exitoFondo,
                  borderRadius: BorderRadius.circular(AppTemas.radioPill),
                ),
                child: Text(
                  reserva.estado,
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: cancelada ? AppTemas.error : AppTemas.exito,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTemas.espaciadoXs),
          Text('${reserva.lugarNombre} · ${reserva.mesaAsignada}', style: tema.textTheme.bodyMedium),
          const SizedBox(height: 2),
          Text(
            '${reserva.personas} personas · ${reserva.fecha} a las ${reserva.hora} hrs',
            style: tema.textTheme.bodyMedium,
          ),
          if (puedeCancelar) ...[
            const SizedBox(height: AppTemas.espaciadoSm),
            OrbiaBoton(
              texto: 'Cancelar reserva',
              variante: OrbiaBotonVariante.peligro,
              onPressed: onCancelar,
            ),
          ],
        ],
      ),
    );
  }
}

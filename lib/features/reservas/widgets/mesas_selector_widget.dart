import 'package:flutter/material.dart';
import '../../../core/temas.dart';
import '../../../core/widgets/orbia_tarjeta.dart';
import '../disponibilidad_pura.dart';

/// Paso "Elige tu mesa": muestra disponibilidad, motivo de bloqueo y mesa recomendada.
class MesasSelectorWidget extends StatelessWidget {
  final List<MesaDisponibilidad> mesas;
  final String? mesaSeleccionadaId;
  final ValueChanged<MesaDisponibilidad> onSeleccionar;

  const MesasSelectorWidget({
    super.key,
    required this.mesas,
    required this.mesaSeleccionadaId,
    required this.onSeleccionar,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Elige tu mesa', style: tema.textTheme.titleSmall),
        const SizedBox(height: AppTemas.espaciadoSm),
        ...mesas.map((m) {
          final seleccionada = m.id == mesaSeleccionadaId;
          final colorEstado = m.estaDisponible ? AppTemas.exito : AppTemas.error;

          return Padding(
            padding: const EdgeInsets.only(bottom: AppTemas.espaciadoSm),
            child: Opacity(
              opacity: m.estaDisponible ? 1.0 : 0.55,
              child: OrbiaTarjeta(
                resaltada: seleccionada && m.estaDisponible,
                onTap: m.estaDisponible ? () => onSeleccionar(m) : null,
                child: Row(
                  children: [
                    Icon(
                      m.estaDisponible ? Icons.table_restaurant : Icons.block,
                      color: colorEstado,
                    ),
                    const SizedBox(width: AppTemas.espaciadoMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.nombre, style: tema.textTheme.titleSmall),
                          Text(
                            m.estaDisponible
                                ? 'Capacidad: ${m.capacidad} personas · Disponible'
                                : '${m.motivo ?? 'No disponible'} · Cap. ${m.capacidad}p',
                            style: tema.textTheme.bodySmall?.copyWith(color: colorEstado),
                          ),
                        ],
                      ),
                    ),
                    if (m.esRecomendada && m.estaDisponible)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: AppTemas.espaciadoSm, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTemas.exitoFondo,
                          borderRadius: BorderRadius.circular(AppTemas.radioPill),
                        ),
                        child: Text(
                          'Recomendada',
                          style: tema.textTheme.bodySmall?.copyWith(color: AppTemas.exito),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

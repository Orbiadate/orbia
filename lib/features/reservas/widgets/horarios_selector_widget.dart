import 'package:flutter/material.dart';
import '../../../core/temas.dart';
import '../../../core/widgets/orbia_chip.dart';

/// Selector visual de horarios disponibles, ocupados y alternativas cercanas.
class HorariosSelectorWidget extends StatelessWidget {
  final List<String> horasTotales;
  final List<String> horasDisponibles;
  final List<String> alternativas;
  final String? horaSeleccionada;
  final String? errorValidacion;
  final void Function(String hora, bool libre) onTapHora;
  final ValueChanged<String> onTapAlternativa;

  const HorariosSelectorWidget({
    super.key,
    required this.horasTotales,
    required this.horasDisponibles,
    required this.alternativas,
    required this.horaSeleccionada,
    required this.errorValidacion,
    required this.onTapHora,
    required this.onTapAlternativa,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppTemas.espaciadoSm,
          runSpacing: AppTemas.espaciadoXs,
          children: horasTotales.map((h) {
            final libre = horasDisponibles.contains(h);
            return OrbiaChip(
              etiqueta: libre ? h : '$h (Ocupado)',
              seleccionado: horaSeleccionada == h,
              onSelected: (_) => onTapHora(h, libre),
            );
          }).toList(),
        ),
        if (errorValidacion != null) ...[
          const SizedBox(height: AppTemas.espaciadoMd),
          Text(errorValidacion!, style: tema.textTheme.bodyMedium?.copyWith(color: AppTemas.error)),
          if (alternativas.isNotEmpty) ...[
            const SizedBox(height: AppTemas.espaciadoXs),
            Text('Alternativas cercanas:', style: tema.textTheme.bodySmall),
            const SizedBox(height: AppTemas.espaciadoXs),
            Wrap(
              spacing: AppTemas.espaciadoSm,
              children: alternativas
                  .map((alt) => OrbiaChip(etiqueta: alt, onSelected: (_) => onTapAlternativa(alt)))
                  .toList(),
            ),
          ],
        ],
      ],
    );
  }
}

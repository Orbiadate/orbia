import 'package:flutter/material.dart';
import '../../../core/temas.dart';
import '../../../core/widgets/orbia_tarjeta.dart';
import '../lugar_modelos.dart';

/// Tarjeta de local usando OrbiaTarjeta y estilos centralizados.
class LocalCardWidget extends StatelessWidget {
  final Local local;
  final VoidCallback onTap;

  const LocalCardWidget({super.key, required this.local, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return OrbiaTarjeta(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  local.nombre,
                  style: tema.textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppTemas.espaciadoSm),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTemas.espaciadoSm,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppTemas.superficieAlt,
                  borderRadius: BorderRadius.circular(AppTemas.radioPill),
                  border: Border.all(color: AppTemas.borde),
                ),
                child: Text(local.categoria.nombre, style: tema.textTheme.bodySmall),
              ),
            ],
          ),
          const SizedBox(height: AppTemas.espaciadoXs),
          Text(
            local.descripcion,
            style: tema.textTheme.bodyMedium,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppTemas.espaciadoSm),
          Row(
            children: [
              const Icon(Icons.schedule, size: 14, color: AppTemas.textoSecundario),
              const SizedBox(width: 4),
              Expanded(
                child: Text(local.horario, style: tema.textTheme.bodySmall, overflow: TextOverflow.ellipsis),
              ),
              Text('${local.mesas} mesas', style: tema.textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}

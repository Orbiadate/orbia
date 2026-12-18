import 'package:flutter/material.dart';
import '../../../core/temas.dart';
import '../../../core/widgets/orbia_boton.dart';
import '../../../core/widgets/orbia_tarjeta.dart';
import '../disponibilidad_pura.dart';

/// Croquis interactivo del local para elegir N mesas según posición (x, y).
class CroquisMesasWidget extends StatelessWidget {
  final List<MesaCroquisEstado> mesas;
  final List<String> seleccionadasIds;
  final int necesarias;
  final bool estanJuntas;
  final ValueChanged<String> onToggleMesa;
  final VoidCallback onElegirPorMi;
  final VoidCallback onUsarSugeridas;

  const CroquisMesasWidget({
    super.key,
    required this.mesas,
    required this.seleccionadasIds,
    required this.necesarias,
    required this.estanJuntas,
    required this.onToggleMesa,
    required this.onElegirPorMi,
    required this.onUsarSugeridas,
  });

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final faltan = (necesarias - seleccionadasIds.length).clamp(0, necesarias);
    final tituloPaso = faltan > 0
        ? 'Elige $faltan mesa${faltan > 1 ? 's' : ''} (cap. 4p c/u)'
        : 'Selección completa ($necesarias mesa${necesarias > 1 ? 's' : ''})';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text(tituloPaso, style: tema.textTheme.titleSmall)),
            TextButton.icon(
              onPressed: onElegirPorMi,
              icon: const Icon(Icons.auto_fix_high, size: 16),
              label: const Text('Elegir por mí'),
            ),
          ],
        ),
        const SizedBox(height: AppTemas.espaciadoXs),
        OrbiaTarjeta(
          padding: const EdgeInsets.all(AppTemas.espaciadoSm),
          child: AspectRatio(
            aspectRatio: 16 / 10,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final h = constraints.maxHeight;
                final tam = (w * 0.14).clamp(44.0, 64.0);
                return Stack(
                  children: mesas.map((estado) {
                    final m = estado.mesa;
                    final sel = seleccionadasIds.contains(m.id);
                    final bg = estado.ocupada
                        ? AppTemas.errorFondo
                        : sel
                            ? AppTemas.primario
                            : estado.esRecomendada
                                ? AppTemas.exitoFondo
                                : AppTemas.superficieAlt;
                    final borde = estado.ocupada
                        ? AppTemas.error
                        : sel
                            ? AppTemas.textoClaro
                            : estado.esRecomendada
                                ? AppTemas.exito
                                : AppTemas.borde;
                    return Positioned(
                      left: (m.x * w - tam / 2).clamp(0.0, w - tam),
                      top: (m.y * h - tam / 2).clamp(0.0, h - tam),
                      width: tam,
                      height: tam,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(
                          m.forma == 'redonda' ? AppTemas.radioPill : AppTemas.radioSm,
                        ),
                        onTap: estado.ocupada ? null : () => onToggleMesa(m.id),
                        child: Container(
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(
                              m.forma == 'redonda' ? AppTemas.radioPill : AppTemas.radioSm,
                            ),
                            border: Border.all(color: borde, width: sel ? 2 : 1),
                          ),
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(m.id, style: tema.textTheme.bodySmall?.copyWith(color: AppTemas.textoClaro)),
                              Text('4p', style: tema.textTheme.bodySmall),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: AppTemas.espaciadoXs),
        Wrap(
          spacing: AppTemas.espaciadoMd,
          children: [
            _leyenda(tema, AppTemas.superficieAlt, 'Libre'),
            _leyenda(tema, AppTemas.primario, 'Elegida'),
            _leyenda(tema, AppTemas.exitoFondo, 'Recomendada'),
            _leyenda(tema, AppTemas.errorFondo, 'Ocupada'),
          ],
        ),
        if (!estanJuntas && faltan == 0) ...[
          const SizedBox(height: AppTemas.espaciadoSm),
          OrbiaTarjeta(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Estas mesas no están juntas',
                  style: tema.textTheme.titleSmall?.copyWith(color: AppTemas.advertencia),
                ),
                const SizedBox(height: AppTemas.espaciadoXs),
                OrbiaBoton(
                  texto: 'Usar grupo más cercano sugerido',
                  variante: OrbiaBotonVariante.secundario,
                  onPressed: onUsarSugeridas,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _leyenda(ThemeData tema, Color color, String texto) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(texto, style: tema.textTheme.bodySmall),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import '../../../core/temas.dart';
import '../../../core/widgets/orbia_boton.dart';
import '../reserva_modelos.dart';

/// Diálogo de detalle completo de una reservación (lugar, local, fecha, hora, personas, mesas y estado).
class ReservaDetalleDialog extends StatelessWidget {
  final Reserva reserva;
  final bool puedeCancelar;
  final VoidCallback onCancelar;

  const ReservaDetalleDialog({
    super.key,
    required this.reserva,
    required this.puedeCancelar,
    required this.onCancelar,
  });

  Widget _fila(ThemeData tema, String etiqueta, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(etiqueta, style: tema.textTheme.bodyMedium),
          const SizedBox(width: AppTemas.espaciadoSm),
          Flexible(
            child: Text(valor, style: tema.textTheme.titleSmall, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return AlertDialog(
      title: Text(reserva.localNombre),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _fila(tema, 'Lugar', reserva.lugarNombre),
          _fila(tema, 'Local', reserva.localNombre),
          _fila(tema, 'Fecha', reserva.fecha),
          _fila(tema, 'Hora', '${reserva.hora} hrs'),
          _fila(tema, 'Personas', '${reserva.personas}'),
          _fila(tema, 'Mesas', reserva.mesaAsignada),
          _fila(tema, 'Estado', reserva.estado),
        ],
      ),
      actions: [
        if (puedeCancelar)
          OrbiaBoton(
            texto: 'Cancelar reserva',
            variante: OrbiaBotonVariante.peligro,
            onPressed: () {
              Navigator.pop(context);
              onCancelar();
            },
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cerrar')),
      ],
    );
  }
}

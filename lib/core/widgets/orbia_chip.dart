import 'package:flutter/material.dart';
import '../temas.dart';

/// Chip reutilizable de ORBIA para categorías, horarios y filtros.
class OrbiaChip extends StatelessWidget {
  final String etiqueta;
  final bool seleccionado;
  final ValueChanged<bool>? onSelected;
  final IconData? icono;

  const OrbiaChip({
    super.key,
    required this.etiqueta,
    this.seleccionado = false,
    this.onSelected,
    this.icono,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      avatar: icono != null
          ? Icon(
              icono,
              size: 16,
              color: seleccionado ? AppTemas.textoClaro : AppTemas.textoSecundario,
            )
          : null,
      label: Text(etiqueta),
      selected: seleccionado,
      onSelected: onSelected,
    );
  }
}

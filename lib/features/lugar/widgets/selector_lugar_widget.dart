import 'package:flutter/material.dart';
import '../lugar_controller.dart';

/// Selector de lugar sincronizado con LugarController.
class SelectorLugarWidget extends StatelessWidget {
  const SelectorLugarWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final lugares = lugarController.lugares;
    if (lugares.isEmpty) return const SizedBox.shrink();

    return DropdownButtonFormField<String>(
      value: lugarController.lugarSeleccionadoId,
      decoration: const InputDecoration(
        labelText: 'Lugar',
        prefixIcon: Icon(Icons.location_on_outlined),
      ),
      items: lugares
          .map((l) => DropdownMenuItem<String>(
                value: l.id,
                child: Text('${l.nombre} · ${l.zona}', overflow: TextOverflow.ellipsis),
              ))
          .toList(),
      onChanged: (nuevoId) {
        if (nuevoId != null) lugarController.seleccionarLugar(nuevoId);
      },
    );
  }
}

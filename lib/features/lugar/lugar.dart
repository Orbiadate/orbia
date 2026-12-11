import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/temas.dart';
import '../../core/widgets/orbia_chip.dart';
import '../../core/widgets/orbia_estado_vacio.dart';
import 'lugar_controller.dart';
import 'widgets/local_card_widget.dart';
import 'widgets/selector_lugar_widget.dart';

/// Pantalla del dominio Lugar (lista de locales filtrada por lugar y categoría).
class LugarView extends StatefulWidget {
  const LugarView({super.key});

  @override
  State<LugarView> createState() => _LugarViewState();
}

class _LugarViewState extends State<LugarView> {
  @override
  void initState() {
    super.initState();
    if (lugarController.lugares.isEmpty) lugarController.cargarInicial();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lugares y locales'),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
      ),
      body: AnimatedBuilder(
        animation: lugarController,
        builder: (context, _) {
          final cats = lugarController.categoriasDisponibles;
          final locales = lugarController.localesFiltrados;

          return ListView(
            padding: const EdgeInsets.all(AppTemas.espaciadoMd),
            children: [
              const SelectorLugarWidget(),
              const SizedBox(height: AppTemas.espaciadoSm),
              Wrap(
                spacing: AppTemas.espaciadoSm,
                runSpacing: AppTemas.espaciadoXs,
                children: [
                  OrbiaChip(
                    etiqueta: 'Todas',
                    seleccionado: lugarController.categoriaSeleccionada == null,
                    onSelected: (_) => lugarController.seleccionarCategoria(null),
                  ),
                  ...cats.map(
                    (c) => OrbiaChip(
                      etiqueta: c,
                      seleccionado: lugarController.categoriaSeleccionada == c,
                      onSelected: (_) => lugarController.seleccionarCategoria(c),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTemas.espaciadoMd),
              if (locales.isEmpty)
                const OrbiaEstadoVacio(
                  icono: Icons.storefront_outlined,
                  titulo: 'No hay locales en esta categoría',
                  descripcion: 'Elige otra categoría para explorar más opciones.',
                )
              else
                ...locales.map(
                  (loc) => Padding(
                    padding: const EdgeInsets.only(bottom: AppTemas.espaciadoSm),
                    child: LocalCardWidget(
                      local: loc,
                      onTap: () => context.push('/local?id=${loc.id}'),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

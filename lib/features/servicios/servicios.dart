import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/temas.dart';
import '../../core/widgets/orbia_boton.dart';
import '../../core/widgets/orbia_campo_texto.dart';
import '../../core/widgets/orbia_chip.dart';
import '../../core/widgets/orbia_estado_vacio.dart';
import '../../core/widgets/orbia_skeleton.dart';
import '../lugar/lugar_controller.dart';
import '../lugar/widgets/local_card_widget.dart';
import '../lugar/widgets/selector_lugar_widget.dart';

/// Pestaña Inicio: Descubrir lugar -> categorías -> locales (Fase 3).
class ServiciosView extends StatefulWidget {
  const ServiciosView({super.key});

  @override
  State<ServiciosView> createState() => _ServiciosViewState();
}

class _ServiciosViewState extends State<ServiciosView> {
  final _busquedaCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (lugarController.lugares.isEmpty) {
      lugarController.cargarInicial();
    }
  }

  @override
  void dispose() {
    _busquedaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('ORBIA · Inicio')),
      body: AnimatedBuilder(
        animation: lugarController,
        builder: (context, _) {
          if (lugarController.error != null && lugarController.lugares.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(AppTemas.espaciadoMd),
              child: OrbiaEstadoVacio(
                icono: Icons.wifi_off_outlined,
                titulo: 'Error al cargar lugares',
                descripcion: lugarController.error!,
                accion: OrbiaBoton(texto: 'Reintentar', onPressed: lugarController.reintentar),
              ),
            );
          }

          final categorias = lugarController.categoriasDisponibles;
          final locales = lugarController.localesFiltrados;

          return ListView(
            padding: const EdgeInsets.all(AppTemas.espaciadoMd),
            children: [
              if (lugarController.cargando && lugarController.lugares.isEmpty) ...[
                const OrbiaTarjetaSkeleton(),
                const SizedBox(height: AppTemas.espaciadoMd),
                const OrbiaTarjetaSkeleton(),
              ] else ...[
                const SelectorLugarWidget(),
                const SizedBox(height: AppTemas.espaciadoSm),
                if (lugarController.lugarActual != null)
                  Text(lugarController.lugarActual!.descripcion, style: tema.textTheme.bodyMedium),
                const SizedBox(height: AppTemas.espaciadoMd),
                OrbiaCampoTexto(
                  controller: _busquedaCtrl,
                  etiqueta: 'Buscar local por nombre',
                  hint: 'Ej. Terraza, Apple, Café...',
                  icono: Icons.search,
                  onChanged: lugarController.actualizarBusqueda,
                ),
                const SizedBox(height: AppTemas.espaciadoSm),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      OrbiaChip(
                        etiqueta: 'Todas',
                        seleccionado: lugarController.categoriaSeleccionada == null,
                        onSelected: (_) => lugarController.seleccionarCategoria(null),
                      ),
                      ...categorias.map(
                        (cat) => Padding(
                          padding: const EdgeInsets.only(left: AppTemas.espaciadoSm),
                          child: OrbiaChip(
                            etiqueta: cat,
                            seleccionado: lugarController.categoriaSeleccionada == cat,
                            onSelected: (_) => lugarController.seleccionarCategoria(cat),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppTemas.espaciadoMd),
                if (lugarController.error != null)
                  OrbiaEstadoVacio(
                    icono: Icons.error_outline,
                    titulo: 'No pudimos cargar los locales',
                    descripcion: lugarController.error!,
                    accion: OrbiaBoton(texto: 'Reintentar', onPressed: lugarController.reintentar),
                  )
                else if (lugarController.cargandoLocales)
                  const Column(
                    children: [
                      OrbiaTarjetaSkeleton(),
                      SizedBox(height: AppTemas.espaciadoSm),
                      OrbiaTarjetaSkeleton(),
                    ],
                  )
                else if (locales.isEmpty)
                  const OrbiaEstadoVacio(
                    icono: Icons.storefront_outlined,
                    titulo: 'No hay locales en esta categoría',
                    descripcion: 'Prueba seleccionando otra categoría o limpia el buscador.',
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final esEscritorio = constraints.maxWidth >= 720;
                      if (!esEscritorio) {
                        return Column(
                          children: locales
                              .map((loc) => Padding(
                                    padding: const EdgeInsets.only(bottom: AppTemas.espaciadoSm),
                                    child: LocalCardWidget(
                                      local: loc,
                                      onTap: () => context.push('/local?id=${loc.id}'),
                                    ),
                                  ))
                              .toList(),
                        );
                      }
                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: locales.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: AppTemas.espaciadoMd,
                          mainAxisSpacing: AppTemas.espaciadoMd,
                          childAspectRatio: 2.3,
                        ),
                        itemBuilder: (_, i) => LocalCardWidget(
                          local: locales[i],
                          onTap: () => context.push('/local?id=${locales[i].id}'),
                        ),
                      );
                    },
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}

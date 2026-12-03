import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/temas.dart';
import 'lugar_controller.dart';

/// Selector de lugar reutilizable para sincronizar Plaza entre vistas
class SelectorLugarWidget extends StatelessWidget {
  final VoidCallback? onChanged;
  const SelectorLugarWidget({super.key, this.onChanged});

  @override
  Widget build(BuildContext context) {
    final lugares = lugarController.lugares;
    if (lugares.isEmpty) return const SizedBox.shrink();

    return DropdownButtonFormField<String>(
      value: lugarController.lugarSeleccionadoId,
      decoration: const InputDecoration(
        labelText: 'Lugar (Plaza)',
        prefixIcon: Icon(Icons.location_on_outlined),
      ),
      items: lugares
          .map((l) => DropdownMenuItem<String>(
                value: l['id'].toString(),
                child: Text(l['nombre'].toString()),
              ))
          .toList(),
      onChanged: (nuevoId) async {
        if (nuevoId == null) return;
        await lugarController.seleccionarLugar(nuevoId);
        onChanged?.call();
      },
    );
  }
}

/// Pantalla del dominio Lugar con selector de plaza, categorías y locales filtrados
class LugarView extends StatefulWidget {
  const LugarView({super.key});

  @override
  State<LugarView> createState() => _LugarViewState();
}

class _LugarViewState extends State<LugarView> {
  @override
  void initState() {
    super.initState();
    lugarController.cargarLugares();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lugares y Locales'),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
      ),
      body: AnimatedBuilder(
        animation: lugarController,
        builder: (context, _) {
          final lugar = lugarController.lugarActual;
          final categorias = lugarController.categorias;
          final locales = lugarController.locales;

          return ListView(
            padding: const EdgeInsets.all(AppTemas.espaciadoMd),
            children: [
              const SelectorLugarWidget(),
              const SizedBox(height: AppTemas.espaciadoMd),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppTemas.espaciadoMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(lugar['nombre']?.toString() ?? '', style: tema.textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(lugar['subtitulo']?.toString() ?? '', style: tema.textTheme.bodyMedium),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTemas.espaciadoSm),
              Wrap(
                spacing: AppTemas.espaciadoSm,
                children: [
                  ChoiceChip(
                    label: const Text('Todas'),
                    selected: lugarController.categoriaSeleccionada == null,
                    onSelected: (_) => lugarController.seleccionarCategoria(null),
                  ),
                  ...categorias.map(
                    (cat) => ChoiceChip(
                      label: Text(cat),
                      selected: lugarController.categoriaSeleccionada == cat,
                      onSelected: (_) => lugarController.seleccionarCategoria(cat),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTemas.espaciadoMd),
              if (lugarController.cargando)
                const Center(child: CircularProgressIndicator())
              else
                ...locales.map(
                  (loc) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.store, color: AppTemas.primario),
                      title: Text('Local ${loc['numeroLocal']} — ${loc['nombre']}'),
                      subtitle: Text('${loc['categoria']} · ${loc['estado'] ?? ''}', style: tema.textTheme.bodyMedium),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/local'),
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

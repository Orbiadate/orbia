import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/temas.dart';
import '../../core/widgets/orbia_boton.dart';
import '../../core/widgets/orbia_tarjeta.dart';
import '../lugar/lugar_modelos.dart';
import 'reservas_controller.dart';

class DatosConfirmacionReserva {
  final Local local;
  final String lugarNombre;
  final int personas;
  final String fecha;
  final String hora;
  final List<String> mesaIds;
  final String mesaNombre;

  const DatosConfirmacionReserva({
    required this.local,
    required this.lugarNombre,
    required this.personas,
    required this.fecha,
    required this.hora,
    required this.mesaIds,
    required this.mesaNombre,
  });
}

/// Pantalla de confirmación con resumen completo (incluyendo todas las mesas elegidas).
class ConfirmacionReservaView extends StatefulWidget {
  final DatosConfirmacionReserva datos;
  const ConfirmacionReservaView({super.key, required this.datos});

  @override
  State<ConfirmacionReservaView> createState() => _ConfirmacionReservaViewState();
}

class _ConfirmacionReservaViewState extends State<ConfirmacionReservaView> {
  bool _guardando = false;
  String? _error;

  Future<void> _confirmar() async {
    setState(() {
      _guardando = true;
      _error = null;
    });
    final res = await reservasController.confirmarReserva(
      local: widget.datos.local,
      lugarNombre: widget.datos.lugarNombre,
      personas: widget.datos.personas,
      fecha: widget.datos.fecha,
      hora: widget.datos.hora,
      mesaIds: widget.datos.mesaIds,
    );
    if (!mounted) return;
    setState(() => _guardando = false);
    if (res.ok) {
      context.go('/reservas');
    } else {
      setState(() => _error = res.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final d = widget.datos;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Confirmar reserva'),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: const EdgeInsets.all(AppTemas.espaciadoMd),
            children: [
              OrbiaTarjeta(
                padding: const EdgeInsets.all(AppTemas.espaciadoLg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Resumen de tu reserva', style: tema.textTheme.titleLarge),
                    const SizedBox(height: AppTemas.espaciadoMd),
                    _fila(tema, Icons.place_outlined, 'Lugar', d.lugarNombre),
                    _fila(tema, Icons.storefront_outlined, 'Local', d.local.nombre),
                    _fila(tema, Icons.table_restaurant_outlined, 'Mesas', d.mesaNombre),
                    _fila(tema, Icons.group_outlined, 'Personas', '${d.personas} personas'),
                    _fila(tema, Icons.calendar_today_outlined, 'Fecha', d.fecha),
                    _fila(tema, Icons.schedule, 'Hora', '${d.hora} hrs'),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: AppTemas.espaciadoMd),
                OrbiaTarjeta(
                  child: Text(_error!, style: tema.textTheme.bodyMedium?.copyWith(color: AppTemas.error)),
                ),
              ],
              const SizedBox(height: AppTemas.espaciadoLg),
              OrbiaBoton(
                texto: 'Confirmar',
                icono: Icons.check_circle_outline,
                cargando: _guardando,
                onPressed: _confirmar,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fila(ThemeData tema, IconData icono, String titulo, String valor) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTemas.espaciadoSm),
      child: Row(
        children: [
          Icon(icono, size: 18, color: AppTemas.primario),
          const SizedBox(width: AppTemas.espaciadoSm),
          Text('$titulo: ', style: tema.textTheme.bodyMedium),
          Expanded(child: Text(valor, style: tema.textTheme.titleSmall)),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../../core/temas.dart';
import '../../core/widgets/orbia_estado_vacio.dart';

/// Pestaña Inicio (Fase 1: estado vacío base del catálogo de lugares y restaurantes).
class ServiciosView extends StatelessWidget {
  const ServiciosView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ORBIA · Inicio')),
      body: const Padding(
        padding: EdgeInsets.all(AppTemas.espaciadoMd),
        child: OrbiaEstadoVacio(
          icono: Icons.restaurant_outlined,
          titulo: 'Descubre restaurantes en Colima',
          descripcion: 'Pronto podrás explorar lugares, categorías y reservar tu mesa.',
        ),
      ),
    );
  }
}

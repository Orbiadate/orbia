import 'lugar_modelos.dart';

/// Contratos desacoplados para lugares y locales (listos para Supabase en Fase C).
abstract class LugaresRepositorio {
  Future<List<Lugar>> listarLugares();
}

abstract class LocalesRepositorio {
  Future<List<Local>> listarLocalesPorLugar(String lugarId);
  Future<Local?> obtenerLocalPorId(String id);
}

List<Mesa> _crearCroquis(int filas, int cols, {String forma = 'cuadrada'}) {
  final lista = <Mesa>[];
  var n = 1;
  for (var r = 0; r < filas; r++) {
    for (var c = 0; c < cols; c++) {
      final x = (c + 0.5) / cols;
      final y = (r + 0.5) / filas;
      lista.add(Mesa(id: 'M$n', nombre: 'Mesa $n', capacidad: 4, x: x, y: y, forma: forma));
      n++;
    }
  }
  return lista;
}

const _lugaresSemilla = <Lugar>[
  Lugar(
    id: 'terraza-san-fernando',
    nombre: 'Terraza de San Fernando',
    zona: 'Constitución, Colima',
    descripcion: 'Restaurantes al aire libre, gastronomía local y espacios familiares.',
  ),
  Lugar(
    id: 'apple-colima',
    nombre: 'Apple',
    zona: 'Zona Norte, Colima',
    descripcion: 'Restaurante y lounge gastronómico con terraza y reservación de mesas.',
  ),
  Lugar(
    id: 'plaza-zentralia',
    nombre: 'Plaza Zentralia',
    zona: 'Av. Felipe Sevilla, Colima',
    descripcion: 'Centro comercial con comida, barbería, belleza y bienestar.',
  ),
];

const _catComida = Categoria(id: 'comida', nombre: 'Comida');
const _catBarberia = Categoria(id: 'barberia', nombre: 'Barbería');
const _catBelleza = Categoria(id: 'belleza', nombre: 'Belleza');
const _catSalud = Categoria(id: 'salud', nombre: 'Salud');

final _localesSemilla = <Local>[
  Local(
    id: 'loc-tsf-1',
    lugarId: 'terraza-san-fernando',
    nombre: 'Terraza de San Fernando · Cocina Central',
    categoria: _catComida,
    descripcion: 'Cortes a la parrilla, cocina colimense y coctelería de autor bajo pérgola.',
    horario: 'Lun - Dom · 13:00 a 22:00 hrs',
    horaApertura: '13:00',
    horaCierre: '22:00',
    croquisMesas: _crearCroquis(2, 4), // 8 mesas de 4p
    aforo: 32,
    mesas: 8,
  ),
  Local(
    id: 'loc-tsf-2',
    lugarId: 'terraza-san-fernando',
    nombre: 'Café Jardín San Fernando',
    categoria: _catComida,
    descripcion: 'Desayunos, café de especialidad de Comala y panadería artesanal.',
    horario: 'Lun - Dom · 08:00 a 16:00 hrs',
    horaApertura: '08:00',
    horaCierre: '16:00',
    croquisMesas: _crearCroquis(2, 3, forma: 'redonda'), // 6 mesas de 4p
    aforo: 24,
    mesas: 6,
  ),
  Local(
    id: 'loc-tsf-3',
    lugarId: 'terraza-san-fernando',
    nombre: 'El Filo Barber Club',
    categoria: _catBarberia,
    descripcion: 'Cortes clásicos, arreglo de barba con toalla caliente y cuidado masculino.',
    horario: 'Mar - Dom · 10:00 a 20:00 hrs',
    horaApertura: '10:00',
    horaCierre: '20:00',
    croquisMesas: _crearCroquis(1, 4), // 4 estaciones
    aforo: 16,
    mesas: 4,
  ),
  Local(
    id: 'loc-app-1',
    lugarId: 'apple-colima',
    nombre: 'Apple · Salón Principal',
    categoria: _catComida,
    descripcion: 'Cocina contemporánea, pastas frescas y cenas con reservación por mesa.',
    horario: 'Mar - Dom · 13:00 a 23:00 hrs',
    horaApertura: '13:00',
    horaCierre: '23:00',
    croquisMesas: _crearCroquis(3, 4), // 12 mesas de 4p
    aforo: 48,
    mesas: 12,
  ),
  Local(
    id: 'loc-app-2',
    lugarId: 'apple-colima',
    nombre: 'Apple · Terraza Lounge',
    categoria: _catComida,
    descripcion: 'Tapas para compartir, bebidas sin alcohol y mesas privadas al aire libre.',
    horario: 'Mié - Dom · 17:00 a 23:00 hrs',
    horaApertura: '17:00',
    horaCierre: '23:00',
    croquisMesas: _crearCroquis(2, 3, forma: 'redonda'), // 6 mesas de 4p
    aforo: 24,
    mesas: 6,
  ),
  Local(
    id: 'loc-app-3',
    lugarId: 'apple-colima',
    nombre: 'Studio Aura Colima',
    categoria: _catBelleza,
    descripcion: 'Peinado, manicura spa y tratamientos faciales con cita previa.',
    horario: 'Lun - Sáb · 10:00 a 19:00 hrs',
    horaApertura: '10:00',
    horaCierre: '19:00',
    croquisMesas: _crearCroquis(1, 4),
    aforo: 16,
    mesas: 4,
  ),
  Local(
    id: 'loc-zen-1',
    lugarId: 'plaza-zentralia',
    nombre: 'Trattoria Zentralia',
    categoria: _catComida,
    descripcion: 'Pizzas al horno de piedra, ensaladas y mesas para grupos.',
    horario: 'Lun - Dom · 12:00 a 22:00 hrs',
    horaApertura: '12:00',
    horaCierre: '22:00',
    croquisMesas: _crearCroquis(3, 4), // 12 mesas de 4p
    aforo: 48,
    mesas: 12,
  ),
  Local(
    id: 'loc-zen-2',
    lugarId: 'plaza-zentralia',
    nombre: 'Barbería Zentralia',
    categoria: _catBarberia,
    descripcion: 'Estilismo masculino y perfilado exprés.',
    horario: 'Lun - Sáb · 10:00 a 20:00 hrs',
    horaApertura: '10:00',
    horaCierre: '20:00',
    croquisMesas: _crearCroquis(1, 4),
    aforo: 16,
    mesas: 4,
  ),
  Local(
    id: 'loc-zen-3',
    lugarId: 'plaza-zentralia',
    nombre: 'Clínica Vital',
    categoria: _catSalud,
    descripcion: 'Valoraciones preventivas y atención nutricional.',
    horario: 'Lun - Vie · 09:00 a 18:00 hrs',
    horaApertura: '09:00',
    horaCierre: '18:00',
    croquisMesas: _crearCroquis(1, 3),
    aforo: 12,
    mesas: 3,
  ),
];

class SemillaLugaresRepositorio implements LugaresRepositorio {
  @override
  Future<List<Lugar>> listarLugares() async => List<Lugar>.unmodifiable(_lugaresSemilla);
}

class SemillaLocalesRepositorio implements LocalesRepositorio {
  @override
  Future<List<Local>> listarLocalesPorLugar(String lugarId) async =>
      List<Local>.unmodifiable(_localesSemilla.where((l) => l.lugarId == lugarId));

  @override
  Future<Local?> obtenerLocalPorId(String id) async {
    for (final local in _localesSemilla) {
      if (local.id == id) return local;
    }
    return null;
  }
}

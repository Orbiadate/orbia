import 'lugar_modelos.dart';

/// Contratos desacoplados para lugares y locales (listos para Supabase en Fase C).
abstract class LugaresRepositorio {
  Future<List<Lugar>> listarLugares();
}

abstract class LocalesRepositorio {
  Future<List<Local>> listarLocalesPorLugar(String lugarId);
  Future<Local?> obtenerLocalPorId(String id);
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

const _localesSemilla = <Local>[
  Local(
    id: 'loc-tsf-1',
    lugarId: 'terraza-san-fernando',
    nombre: 'Terraza de San Fernando · Cocina Central',
    categoria: _catComida,
    descripcion: 'Cortes a la parrilla, cocina colimense y coctelería de autor bajo pérgola.',
    horario: 'Lun - Dom · 13:00 a 22:00 hrs',
    horaApertura: '13:00',
    horaCierre: '22:00',
    capacidadesMesas: [2, 2, 4, 4, 6, 8],
    aforo: 80,
    mesas: 6,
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
    capacidadesMesas: [2, 2, 4, 4],
    aforo: 36,
    mesas: 4,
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
    capacidadesMesas: [1, 1, 2],
    aforo: 12,
    mesas: 3,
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
    capacidadesMesas: [2, 4, 4, 6, 8],
    aforo: 64,
    mesas: 5,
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
    capacidadesMesas: [2, 2, 4, 6],
    aforo: 40,
    mesas: 4,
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
    capacidadesMesas: [1, 2, 2],
    aforo: 15,
    mesas: 3,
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
    capacidadesMesas: [2, 4, 4, 6, 8],
    aforo: 70,
    mesas: 5,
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
    capacidadesMesas: [1, 1, 2],
    aforo: 10,
    mesas: 3,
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
    capacidadesMesas: [1, 2],
    aforo: 12,
    mesas: 2,
  ),
];

class SemillaLugaresRepositorio implements LugaresRepositorio {
  @override
  Future<List<Lugar>> listarLugares() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return List<Lugar>.unmodifiable(_lugaresSemilla);
  }
}

class SemillaLocalesRepositorio implements LocalesRepositorio {
  @override
  Future<List<Local>> listarLocalesPorLugar(String lugarId) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return List<Local>.unmodifiable(
      _localesSemilla.where((l) => l.lugarId == lugarId),
    );
  }

  @override
  Future<Local?> obtenerLocalPorId(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    for (final local in _localesSemilla) {
      if (local.id == id) return local;
    }
    return null;
  }
}

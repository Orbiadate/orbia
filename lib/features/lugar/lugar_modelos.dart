// Modelos inmutables del dominio Descubrir (Lugar, Local, Categoria, Mesa) con fromJson/toJson.

class Categoria {
  final String id;
  final String nombre;

  const Categoria({required this.id, required this.nombre});

  factory Categoria.fromJson(Map<String, dynamic> json) => Categoria(
        id: json['id']?.toString() ?? '',
        nombre: json['nombre']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {'id': id, 'nombre': nombre};
}

class Mesa {
  final String id;
  final String nombre;
  final int capacidad;
  final double x;
  final double y;
  final String forma;
  final double tamano;

  const Mesa({
    required this.id,
    required this.nombre,
    this.capacidad = 4,
    required this.x,
    required this.y,
    this.forma = 'cuadrada',
    this.tamano = 1.0,
  });

  factory Mesa.fromJson(Map<String, dynamic> json) => Mesa(
        id: json['id']?.toString() ?? '',
        nombre: json['nombre']?.toString() ?? '',
        capacidad: (json['capacidad'] as num?)?.toInt() ?? 4,
        x: (json['x'] as num?)?.toDouble() ?? 0.5,
        y: (json['y'] as num?)?.toDouble() ?? 0.5,
        forma: json['forma']?.toString() ?? 'cuadrada',
        tamano: (json['tamano'] as num?)?.toDouble() ?? 1.0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'capacidad': capacidad,
        'x': x,
        'y': y,
        'forma': forma,
        'tamano': tamano,
      };
}

class Lugar {
  final String id;
  final String nombre;
  final String zona;
  final String descripcion;

  const Lugar({
    required this.id,
    required this.nombre,
    required this.zona,
    required this.descripcion,
  });

  factory Lugar.fromJson(Map<String, dynamic> json) => Lugar(
        id: json['id']?.toString() ?? '',
        nombre: json['nombre']?.toString() ?? '',
        zona: json['zona']?.toString() ?? '',
        descripcion: json['descripcion']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nombre': nombre,
        'zona': zona,
        'descripcion': descripcion,
      };
}

class Local {
  final String id;
  final String lugarId;
  final String nombre;
  final Categoria categoria;
  final String descripcion;
  final String horario;
  final String horaApertura;
  final String horaCierre;
  final List<Mesa> croquisMesas;
  final int aforo;
  final int mesas;

  const Local({
    required this.id,
    required this.lugarId,
    required this.nombre,
    required this.categoria,
    required this.descripcion,
    required this.horario,
    this.horaApertura = '13:00',
    this.horaCierre = '23:00',
    required this.croquisMesas,
    required this.aforo,
    required this.mesas,
  });

  factory Local.fromJson(Map<String, dynamic> json) {
    final catRaw = json['categoria'];
    final categoria = catRaw is Map<String, dynamic>
        ? Categoria.fromJson(catRaw)
        : Categoria(
            id: catRaw?.toString().toLowerCase() ?? 'comida',
            nombre: catRaw?.toString() ?? 'Comida',
          );
    final mesasRaw = json['croquisMesas'];
    final listaMesas = mesasRaw is List
        ? mesasRaw.map((e) => Mesa.fromJson(Map<String, dynamic>.from(e as Map))).toList()
        : <Mesa>[];
    return Local(
      id: json['id']?.toString() ?? '',
      lugarId: json['lugarId']?.toString() ?? '',
      nombre: json['nombre']?.toString() ?? '',
      categoria: categoria,
      descripcion: json['descripcion']?.toString() ?? '',
      horario: json['horario']?.toString() ?? '',
      horaApertura: json['horaApertura']?.toString() ?? '13:00',
      horaCierre: json['horaCierre']?.toString() ?? '23:00',
      croquisMesas: listaMesas,
      aforo: (json['aforo'] as num?)?.toInt() ?? listaMesas.length * 4,
      mesas: (json['mesas'] as num?)?.toInt() ?? listaMesas.length,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'lugarId': lugarId,
        'nombre': nombre,
        'categoria': categoria.toJson(),
        'descripcion': descripcion,
        'horario': horario,
        'horaApertura': horaApertura,
        'horaCierre': horaCierre,
        'croquisMesas': croquisMesas.map((m) => m.toJson()).toList(),
        'aforo': aforo,
        'mesas': mesas,
      };
}

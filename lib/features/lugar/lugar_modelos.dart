// Modelos inmutables del dominio Descubrir (Lugar, Local, Categoria) con fromJson/toJson.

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
  final int aforo;
  final int mesas;

  const Local({
    required this.id,
    required this.lugarId,
    required this.nombre,
    required this.categoria,
    required this.descripcion,
    required this.horario,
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
    return Local(
      id: json['id']?.toString() ?? '',
      lugarId: json['lugarId']?.toString() ?? '',
      nombre: json['nombre']?.toString() ?? '',
      categoria: categoria,
      descripcion: json['descripcion']?.toString() ?? '',
      horario: json['horario']?.toString() ?? '',
      aforo: (json['aforo'] as num?)?.toInt() ?? 0,
      mesas: (json['mesas'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'lugarId': lugarId,
        'nombre': nombre,
        'categoria': categoria.toJson(),
        'descripcion': descripcion,
        'horario': horario,
        'aforo': aforo,
        'mesas': mesas,
      };
}

// Modelo inmutable Reserva con lista mesaIds y fromJson/toJson.

class Reserva {
  final String id;
  final String userId;
  final String localId;
  final String localNombre;
  final String lugarId;
  final String lugarNombre;
  final int personas;
  final String fecha;
  final String hora;
  final List<String> mesaIds;
  final String mesaAsignada;
  final String estado;

  const Reserva({
    required this.id,
    required this.userId,
    required this.localId,
    required this.localNombre,
    required this.lugarId,
    required this.lugarNombre,
    required this.personas,
    required this.fecha,
    required this.hora,
    required this.mesaIds,
    required this.mesaAsignada,
    required this.estado,
  });

  bool get estaCancelada => estado == 'cancelada';

  Reserva copyWith({String? estado}) => Reserva(
        id: id,
        userId: userId,
        localId: localId,
        localNombre: localNombre,
        lugarId: lugarId,
        lugarNombre: lugarNombre,
        personas: personas,
        fecha: fecha,
        hora: hora,
        mesaIds: mesaIds,
        mesaAsignada: mesaAsignada,
        estado: estado ?? this.estado,
      );

  factory Reserva.fromJson(Map<String, dynamic> json) {
    final rawIds = json['mesaIds'];
    final ids = rawIds is List
        ? rawIds.map((e) => e.toString()).toList()
        : (json['mesaId'] != null ? [json['mesaId'].toString()] : <String>[]);
    return Reserva(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      localId: json['localId']?.toString() ?? '',
      localNombre: json['localNombre']?.toString() ?? '',
      lugarId: json['lugarId']?.toString() ?? '',
      lugarNombre: json['lugarNombre']?.toString() ?? '',
      personas: (json['personas'] as num?)?.toInt() ?? 1,
      fecha: json['fecha']?.toString() ?? '',
      hora: json['hora']?.toString() ?? '',
      mesaIds: ids,
      mesaAsignada: json['mesaAsignada']?.toString() ?? ids.join(', '),
      estado: json['estado']?.toString() ?? 'confirmada',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'localId': localId,
        'localNombre': localNombre,
        'lugarId': lugarId,
        'lugarNombre': lugarNombre,
        'personas': personas,
        'fecha': fecha,
        'hora': hora,
        'mesaIds': mesaIds,
        'mesaAsignada': mesaAsignada,
        'estado': estado,
      };
}

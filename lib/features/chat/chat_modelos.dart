// Modelos inmutables del dominio chat (reserva asistida por IA).

class BorradorReservaIA {
  final String? lugarId;
  final String? localId;
  final int? personas;
  final String? fecha;
  final String? hora;

  const BorradorReservaIA({this.lugarId, this.localId, this.personas, this.fecha, this.hora});

  factory BorradorReservaIA.fromJson(Map<String, dynamic> json) => BorradorReservaIA(
        lugarId: json['lugarId']?.toString(),
        localId: json['localId']?.toString(),
        personas: (json['personas'] as num?)?.toInt(),
        fecha: json['fecha']?.toString(),
        hora: json['hora']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        if (lugarId != null) 'lugarId': lugarId,
        if (localId != null) 'localId': localId,
        if (personas != null) 'personas': personas,
        if (fecha != null) 'fecha': fecha,
        if (hora != null) 'hora': hora,
      };
}

class MensajeChat {
  final String texto;
  final bool esUsuario;
  final bool esError;

  const MensajeChat({required this.texto, required this.esUsuario, this.esError = false});
}

class OpcionLocalIA {
  final String id;
  final String nombre;
  const OpcionLocalIA({required this.id, required this.nombre});
}

class RespuestaChatIA {
  final bool ok;
  final BorradorReservaIA borrador;
  final String? pregunta;
  final List<String> opcionesHora;
  final List<OpcionLocalIA> opcionesLocal;
  final bool listoParaCroquis;
  final int tokensUsados;
  final int? mensajesRestantes;
  final String? error;

  const RespuestaChatIA({
    required this.ok,
    this.borrador = const BorradorReservaIA(),
    this.pregunta,
    this.opcionesHora = const [],
    this.opcionesLocal = const [],
    this.listoParaCroquis = false,
    this.tokensUsados = 0,
    this.mensajesRestantes,
    this.error,
  });
}

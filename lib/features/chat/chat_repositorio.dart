import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/api_cliente.dart';
import 'chat_modelos.dart';

/// Contrato desacoplado para el asistente IA (mockeable en pruebas).
abstract class ChatIARepositorio {
  Future<RespuestaChatIA> interpretar({
    required String mensaje,
    required BorradorReservaIA borrador,
    required String conversacionId,
  });
}

class HttpChatIARepositorio implements ChatIARepositorio {
  @override
  Future<RespuestaChatIA> interpretar({
    required String mensaje,
    required BorradorReservaIA borrador,
    required String conversacionId,
  }) async {
    try {
      final headers = <String, String>{'Content-Type': 'application/json'};
      if (ApiCliente.token != null && ApiCliente.token!.isNotEmpty) {
        headers['Authorization'] = 'Bearer ${ApiCliente.token}';
      }
      final res = await http
          .post(
            Uri.parse('${ApiCliente.baseUrl}/tools/chat-reserva'),
            headers: headers,
            body: jsonEncode({
              'mensaje': mensaje,
              'borrador': borrador.toJson(),
              'conversacionId': conversacionId,
            }),
          )
          .timeout(const Duration(seconds: 12));

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200 && data['ok'] == true) {
        final ambig = data['ambiguedad'];
        final opciones = (ambig is Map && ambig['opciones'] is List)
            ? (ambig['opciones'] as List).map((e) => e.toString()).toList()
            : const <String>[];
        final rawLocs = data['opcionesLocal'] as List? ?? const [];
        final opcionesLocal = rawLocs
            .whereType<Map>()
            .map((m) => OpcionLocalIA(id: m['id']?.toString() ?? '', nombre: m['nombre']?.toString() ?? ''))
            .where((o) => o.id.isNotEmpty && o.nombre.isNotEmpty)
            .toList();
        return RespuestaChatIA(
          ok: true,
          borrador: BorradorReservaIA.fromJson(Map<String, dynamic>.from(data['borrador'] as Map? ?? {})),
          pregunta: data['pregunta']?.toString(),
          opcionesHora: opciones,
          opcionesLocal: opcionesLocal,
          listoParaCroquis: data['listoParaCroquis'] == true,
          tokensUsados: (data['tokensUsados'] as num?)?.toInt() ?? 0,
          mensajesRestantes: (data['mensajesRestantes'] as num?)?.toInt(),
        );
      }
      return RespuestaChatIA(
        ok: false,
        borrador: borrador,
        mensajesRestantes: (data['mensajesRestantes'] as num?)?.toInt(),
        error: data['error']?.toString() ?? 'La IA no pudo procesar tu mensaje.',
      );
    } on TimeoutException {
      return RespuestaChatIA(
        ok: false,
        borrador: borrador,
        error: 'La IA tardó demasiado en responder. Puedes reintentar o usar el modo manual.',
      );
    } catch (_) {
      return RespuestaChatIA(
        ok: false,
        borrador: borrador,
        error: 'Error de conexión con el asistente. Puedes usar el modo manual.',
      );
    }
  }
}

import 'package:flutter/material.dart';
import '../../../core/temas.dart';
import '../chat_modelos.dart';

/// Burbuja de mensaje del chat estilizada exclusivamente desde AppTemas.
class ChatBurbujaWidget extends StatelessWidget {
  final MensajeChat mensaje;

  const ChatBurbujaWidget({super.key, required this.mensaje});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final bg = mensaje.esError
        ? AppTemas.errorFondo
        : mensaje.esUsuario
            ? AppTemas.primario
            : AppTemas.superficieAlt;

    return Align(
      alignment: mensaje.esUsuario ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          margin: const EdgeInsets.only(bottom: AppTemas.espaciadoSm),
          padding: const EdgeInsets.symmetric(
            horizontal: AppTemas.espaciadoMd,
            vertical: AppTemas.espaciadoSm,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(AppTemas.radioMd),
            border: mensaje.esError ? Border.all(color: AppTemas.error) : null,
          ),
          child: Text(
            mensaje.texto,
            style: tema.textTheme.bodyLarge?.copyWith(
              color: mensaje.esError ? AppTemas.error : AppTemas.textoClaro,
            ),
          ),
        ),
      ),
    );
  }
}

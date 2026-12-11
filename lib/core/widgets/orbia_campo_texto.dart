import 'package:flutter/material.dart';
import '../temas.dart';

/// Campo de texto genérico reutilizable con estilo centralizado en AppTemas.
class OrbiaCampoTexto extends StatelessWidget {
  final TextEditingController? controller;
  final String etiqueta;
  final String? hint;
  final IconData? icono;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;

  const OrbiaCampoTexto({
    super.key,
    this.controller,
    required this.etiqueta,
    this.hint,
    this.icono,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType,
    this.validator,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: etiqueta,
        hintText: hint,
        prefixIcon: icono != null ? Icon(icono, color: AppTemas.textoSecundario) : null,
        suffixIcon: suffixIcon,
      ),
    );
  }
}

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/api_cliente.dart';

class UsuarioAuth {
  final String id;
  final String nombre;
  final String correo;

  const UsuarioAuth({required this.id, required this.nombre, required this.correo});

  factory UsuarioAuth.fromJson(Map<String, dynamic> json) {
    return UsuarioAuth(
      id: json['id']?.toString() ?? '',
      nombre: json['nombre']?.toString() ?? '',
      correo: json['correo']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'id': id, 'nombre': nombre, 'correo': correo};
}

class AuthResultado {
  final bool ok;
  final UsuarioAuth? usuario;
  final String? token;
  final String? error;

  const AuthResultado({required this.ok, this.usuario, this.token, this.error});
}

/// Contrato desacoplado de autenticación (listo para migrar a Supabase en Fase C).
abstract class AuthRepositorio {
  Future<AuthResultado> iniciarSesion({required String correo, required String contrasena});
  Future<AuthResultado> registrar({
    required String nombre,
    required String correo,
    required String contrasena,
    required String confirmacion,
  });
  Future<UsuarioAuth?> restaurarSesion();
  Future<void> cerrarSesion();
}

class HttpAuthRepositorio implements AuthRepositorio {
  static const _keyToken = 'orbia_jwt_token';
  static const _keyUsuario = 'orbia_usuario_json';

  Future<void> _guardarSesion(String token, UsuarioAuth usuario) async {
    ApiCliente.token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyToken, token);
    await prefs.setString(_keyUsuario, jsonEncode(usuario.toJson()));
  }

  String? _extraerError(Map<String, dynamic> res, String defecto) {
    final errores = res['errores'];
    if (errores is Map && errores.isNotEmpty) return errores.values.first.toString();
    return res['error']?.toString() ?? defecto;
  }

  @override
  Future<AuthResultado> iniciarSesion({required String correo, required String contrasena}) async {
    final res = await ApiCliente.post('/auth/login', {
      'correo': correo.trim(),
      'contrasena': contrasena,
    });
    if (res['ok'] == true && res['token'] is String && res['usuario'] is Map) {
      final usuario = UsuarioAuth.fromJson(Map<String, dynamic>.from(res['usuario'] as Map));
      final token = res['token'] as String;
      await _guardarSesion(token, usuario);
      return AuthResultado(ok: true, usuario: usuario, token: token);
    }
    return AuthResultado(ok: false, error: _extraerError(res, 'No se pudo iniciar sesión'));
  }

  @override
  Future<AuthResultado> registrar({
    required String nombre,
    required String correo,
    required String contrasena,
    required String confirmacion,
  }) async {
    final res = await ApiCliente.post('/auth/registro', {
      'nombre': nombre.trim(),
      'correo': correo.trim(),
      'contrasena': contrasena,
      'confirmacion': confirmacion,
    });
    if (res['ok'] == true && res['token'] is String && res['usuario'] is Map) {
      final usuario = UsuarioAuth.fromJson(Map<String, dynamic>.from(res['usuario'] as Map));
      final token = res['token'] as String;
      await _guardarSesion(token, usuario);
      return AuthResultado(ok: true, usuario: usuario, token: token);
    }
    return AuthResultado(ok: false, error: _extraerError(res, 'No se pudo crear la cuenta'));
  }

  @override
  Future<UsuarioAuth?> restaurarSesion() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_keyToken);
    if (token == null || token.isEmpty) return null;

    ApiCliente.token = token;
    final res = await ApiCliente.get('/auth/yo');
    if (res['ok'] == true && res['usuario'] is Map) {
      final usuario = UsuarioAuth.fromJson(Map<String, dynamic>.from(res['usuario'] as Map));
      await prefs.setString(_keyUsuario, jsonEncode(usuario.toJson()));
      return usuario;
    }
    await cerrarSesion();
    return null;
  }

  @override
  Future<void> cerrarSesion() async {
    ApiCliente.token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyToken);
    await prefs.remove(_keyUsuario);
  }
}

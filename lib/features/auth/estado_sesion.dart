import 'package:flutter/foundation.dart';
import '../reservas/reservas_controller.dart';
import 'auth_repositorio.dart';

/// Estado global de sesión de ORBIA desacoplado detrás de AuthRepositorio.
class EstadoSesion extends ChangeNotifier {
  AuthRepositorio _repositorio;

  EstadoSesion({AuthRepositorio? repositorio})
      : _repositorio = repositorio ?? HttpAuthRepositorio();

  UsuarioAuth? _usuario;
  bool _cargando = false;
  String? _error;

  UsuarioAuth? get usuario => _usuario;
  bool get cargando => _cargando;
  String? get error => _error;
  bool get estaAutenticado => _usuario != null;

  String get usuarioId => _usuario?.id ?? '';
  String get nombreUsuario => _usuario?.nombre ?? 'Invitado';
  String get correoUsuario => _usuario?.correo ?? '';

  void configurarRepositorio(AuthRepositorio repositorio) {
    _repositorio = repositorio;
  }

  void limpiarError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  Future<void> restaurarSesion() async {
    _usuario = await _repositorio.restaurarSesion();
    reservasController.establecerUsuario(_usuario?.id);
    notifyListeners();
  }

  Future<bool> iniciarSesion(String correo, String contrasena) async {
    _cargando = true;
    _error = null;
    notifyListeners();

    try {
      final res = await _repositorio.iniciarSesion(correo: correo, contrasena: contrasena);
      _cargando = false;
      if (res.ok && res.usuario != null) {
        reservasController.limpiarEstado();
        _usuario = res.usuario;
        reservasController.establecerUsuario(_usuario!.id);
        notifyListeners();
        return true;
      }
      _error = res.error ?? 'Correo o contraseña incorrectos';
      notifyListeners();
      return false;
    } catch (_) {
      _cargando = false;
      _error = 'No fue posible conectar con el servidor';
      notifyListeners();
      return false;
    }
  }

  Future<bool> registrar({
    required String nombre,
    required String correo,
    required String contrasena,
    required String confirmacion,
  }) async {
    _cargando = true;
    _error = null;
    notifyListeners();

    try {
      final res = await _repositorio.registrar(
        nombre: nombre,
        correo: correo,
        contrasena: contrasena,
        confirmacion: confirmacion,
      );
      _cargando = false;
      if (res.ok && res.usuario != null) {
        reservasController.limpiarEstado();
        _usuario = res.usuario;
        reservasController.establecerUsuario(_usuario!.id);
        notifyListeners();
        return true;
      }
      _error = res.error ?? 'No se pudo crear la cuenta';
      notifyListeners();
      return false;
    } catch (_) {
      _cargando = false;
      _error = 'No fue posible conectar con el servidor';
      notifyListeners();
      return false;
    }
  }

  Future<void> cerrarSesion() async {
    _usuario = null;
    _error = null;
    reservasController.limpiarEstado();
    await _repositorio.cerrarSesion();
    notifyListeners();
  }
}

final estadoSesion = EstadoSesion();

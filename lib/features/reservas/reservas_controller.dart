import 'package:flutter/foundation.dart';

/// Controlador del dominio reservas separado estrictamente por userId.
class ReservasController extends ChangeNotifier {
  String? _usuarioId;
  final Map<String, List<Map<String, dynamic>>> _reservasPorUsuario = {};

  List<Map<String, dynamic>> get reservas {
    if (_usuarioId == null) return const [];
    return List.unmodifiable(_reservasPorUsuario[_usuarioId] ?? const []);
  }

  void establecerUsuario(String? userId) {
    _usuarioId = userId;
    notifyListeners();
  }

  void limpiarEstado() {
    _usuarioId = null;
    notifyListeners();
  }
}

final reservasController = ReservasController();

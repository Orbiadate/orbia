import 'package:flutter/foundation.dart';

/// Controlador del dominio reservas (Fase 1: estado base vacío).
class ReservasController extends ChangeNotifier {
  List<Map<String, dynamic>> _reservas = [];

  List<Map<String, dynamic>> get reservas => _reservas;

  void limpiarEstado() {
    _reservas = [];
    notifyListeners();
  }
}

final reservasController = ReservasController();

import 'package:flutter/foundation.dart';
import '../../core/api_cliente.dart';

class ServiciosController extends ChangeNotifier {
  bool _cargando = false;
  List<Map<String, dynamic>> _servicios = [];

  bool get cargando => _cargando;
  List<Map<String, dynamic>> get servicios => _servicios;

  Future<void> cargarServicios([String? lugarId]) async {
    _cargando = true;
    notifyListeners();

    final query = (lugarId != null && lugarId.isNotEmpty) ? {'lugarId': lugarId} : null;
    final res = await ApiCliente.get('/servicios', query);
    if (res['ok'] == true && res['servicios'] is List) {
      _servicios = List<Map<String, dynamic>>.from(res['servicios']);
    } else {
      _servicios = [];
    }
    _cargando = false;
    notifyListeners();
  }
}

final serviciosController = ServiciosController();

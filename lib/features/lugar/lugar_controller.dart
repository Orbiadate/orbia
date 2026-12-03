import 'package:flutter/foundation.dart';
import '../../core/api_cliente.dart';

class LugarController extends ChangeNotifier {
  bool _cargando = false;
  List<Map<String, dynamic>> _lugares = [];
  String _lugarSeleccionadoId = 'plaza-central';
  String? _categoriaSeleccionada;
  List<String> _categorias = [];
  List<Map<String, dynamic>> _locales = [];

  bool get cargando => _cargando;
  List<Map<String, dynamic>> get lugares => _lugares;
  String get lugarSeleccionadoId => _lugarSeleccionadoId;
  String? get categoriaSeleccionada => _categoriaSeleccionada;
  List<String> get categorias => _categorias;
  List<Map<String, dynamic>> get locales => _locales;

  Map<String, dynamic> get lugarActual => _lugares.firstWhere(
        (l) => l['id'] == _lugarSeleccionadoId,
        orElse: () => {'id': _lugarSeleccionadoId, 'nombre': 'Plaza Central', 'subtitulo': ''},
      );

  Future<void> cargarLugares() async {
    _cargando = true;
    notifyListeners();

    final res = await ApiCliente.get('/lugares');
    if (res['ok'] == true && res['lugares'] is List) {
      _lugares = List<Map<String, dynamic>>.from(res['lugares']);
      if (_lugares.isNotEmpty && !_lugares.any((l) => l['id'] == _lugarSeleccionadoId)) {
        _lugarSeleccionadoId = _lugares.first['id'].toString();
      }
    }
    await cargarLugar(_lugarSeleccionadoId);
  }

  Future<void> seleccionarLugar(String lugarId) async {
    _lugarSeleccionadoId = lugarId;
    _categoriaSeleccionada = null;
    await cargarLugar(lugarId);
  }

  Future<void> seleccionarCategoria(String? categoria) async {
    _categoriaSeleccionada = categoria;
    await cargarLugar(_lugarSeleccionadoId);
  }

  Future<void> cargarLugar([String? id]) async {
    final targetId = id ?? _lugarSeleccionadoId;
    _cargando = true;
    notifyListeners();

    final query = <String, String>{};
    if (_categoriaSeleccionada != null && _categoriaSeleccionada!.isNotEmpty) {
      query['categoria'] = _categoriaSeleccionada!;
    }
    final res = await ApiCliente.get('/lugares/$targetId', query.isEmpty ? null : query);
    if (res['ok'] == true) {
      if (res['categorias'] is List) {
        _categorias = List<String>.from(res['categorias']);
      }
      if (res['locales'] is List) {
        _locales = List<Map<String, dynamic>>.from(res['locales']);
      }
    }
    _cargando = false;
    notifyListeners();
  }
}

final lugarController = LugarController();

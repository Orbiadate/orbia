import 'package:flutter/foundation.dart';
import '../lugar/lugar_modelos.dart';
import '../lugar/lugar_repositorio.dart';

/// Controlador de detalle de un local conectado a LocalesRepositorio.
class LocalController extends ChangeNotifier {
  LocalesRepositorio _repositorio;

  LocalController({LocalesRepositorio? repositorio})
      : _repositorio = repositorio ?? SemillaLocalesRepositorio();

  bool _cargando = false;
  String? _error;
  Local? _local;

  bool get cargando => _cargando;
  String? get error => _error;
  Local? get local => _local;

  void configurarRepositorio(LocalesRepositorio repositorio) {
    _repositorio = repositorio;
  }

  Future<void> cargarLocal(String id) async {
    _cargando = true;
    _error = null;
    notifyListeners();

    try {
      _local = await _repositorio.obtenerLocalPorId(id);
      if (_local == null) {
        _error = 'No encontramos el local solicitado.';
      }
    } catch (_) {
      _error = 'No pudimos cargar la información del local.';
    }
    _cargando = false;
    notifyListeners();
  }
}

final localController = LocalController();

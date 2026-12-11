import 'package:flutter/foundation.dart';
import 'lugar_modelos.dart';
import 'lugar_repositorio.dart';

/// Controlador de descubrimiento (lugar -> categorías -> locales + búsqueda).
class LugarController extends ChangeNotifier {
  LugaresRepositorio _lugaresRepo;
  LocalesRepositorio _localesRepo;

  LugarController({
    LugaresRepositorio? lugaresRepo,
    LocalesRepositorio? localesRepo,
  })  : _lugaresRepo = lugaresRepo ?? SemillaLugaresRepositorio(),
        _localesRepo = localesRepo ?? SemillaLocalesRepositorio();

  bool _cargandoLugares = false;
  bool _cargandoLocales = false;
  String? _error;
  List<Lugar> _lugares = [];
  String _lugarSeleccionadoId = '';
  List<Local> _localesDelLugar = [];
  String? _categoriaSeleccionada;
  String _busqueda = '';

  bool get cargando => _cargandoLugares || _cargandoLocales;
  bool get cargandoLocales => _cargandoLocales;
  String? get error => _error;
  List<Lugar> get lugares => _lugares;
  String get lugarSeleccionadoId => _lugarSeleccionadoId;
  String? get categoriaSeleccionada => _categoriaSeleccionada;
  String get busqueda => _busqueda;

  Lugar? get lugarActual {
    for (final l in _lugares) {
      if (l.id == _lugarSeleccionadoId) return l;
    }
    return _lugares.isNotEmpty ? _lugares.first : null;
  }

  List<String> get categoriasDisponibles {
    final cats = <String>[];
    for (final loc in _localesDelLugar) {
      if (!cats.contains(loc.categoria.nombre)) cats.add(loc.categoria.nombre);
    }
    return cats;
  }

  List<Local> get localesFiltrados {
    final q = _busqueda.trim().toLowerCase();
    return _localesDelLugar.where((loc) {
      final matchCat = _categoriaSeleccionada == null ||
          loc.categoria.nombre.toLowerCase() == _categoriaSeleccionada!.toLowerCase();
      final matchNombre = q.isEmpty || loc.nombre.toLowerCase().contains(q);
      return matchCat && matchNombre;
    }).toList();
  }

  void configurarRepositorios({LugaresRepositorio? lugaresRepo, LocalesRepositorio? localesRepo}) {
    if (lugaresRepo != null) _lugaresRepo = lugaresRepo;
    if (localesRepo != null) _localesRepo = localesRepo;
  }

  Future<void> cargarInicial() async {
    _cargandoLugares = true;
    _error = null;
    notifyListeners();

    try {
      _lugares = await _lugaresRepo.listarLugares();
      _cargandoLugares = false;
      if (_lugares.isNotEmpty && !_lugares.any((l) => l.id == _lugarSeleccionadoId)) {
        _lugarSeleccionadoId = _lugares.first.id;
      }
      if (_lugarSeleccionadoId.isNotEmpty) {
        await _cargarLocalesDe(_lugarSeleccionadoId);
      } else {
        notifyListeners();
      }
    } catch (_) {
      _cargandoLugares = false;
      _error = 'No pudimos cargar los lugares disponibles.';
      notifyListeners();
    }
  }

  Future<void> seleccionarLugar(String lugarId) async {
    if (_lugarSeleccionadoId == lugarId && _localesDelLugar.isNotEmpty) return;
    _lugarSeleccionadoId = lugarId;
    _categoriaSeleccionada = null;
    _busqueda = '';
    await _cargarLocalesDe(lugarId);
  }

  void seleccionarCategoria(String? categoria) {
    _categoriaSeleccionada = categoria;
    notifyListeners();
  }

  void actualizarBusqueda(String texto) {
    _busqueda = texto;
    notifyListeners();
  }

  Future<void> reintentar() => cargarInicial();

  Future<void> _cargarLocalesDe(String lugarId) async {
    _cargandoLocales = true;
    _error = null;
    notifyListeners();

    try {
      _localesDelLugar = await _localesRepo.listarLocalesPorLugar(lugarId);
      _cargandoLocales = false;
      notifyListeners();
    } catch (_) {
      _cargandoLocales = false;
      _error = 'No pudimos cargar los locales de este lugar.';
      notifyListeners();
    }
  }
}

final lugarController = LugarController();

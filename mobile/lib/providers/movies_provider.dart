import 'package:flutter/foundation.dart';

import '../models/movie.dart';
import '../services/api_service.dart';

class MoviesProvider extends ChangeNotifier {
  MoviesProvider(this._api);

  final ApiService _api;

  List<Movie> _movies = [];
  bool _loading = false;
  String? _error;

  List<Movie> get movies => _movies;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _movies = await _api.getMovies();
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'La respuesta del servidor no tiene el formato esperado';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}

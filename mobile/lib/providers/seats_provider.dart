import 'package:flutter/foundation.dart';

import '../models/seat.dart';
import '../services/api_service.dart';

class SeatsProvider extends ChangeNotifier {
  SeatsProvider(this._api);

  final ApiService _api;
  static const maxSeats = 8;

  int? _showtimeId;
  ShowtimeSeats? _data;
  bool _loading = false;
  String? _error;
  final Set<int> _selectedIds = {};

  ShowtimeSeats? get data => _data;
  bool get loading => _loading;
  String? get error => _error;

  List<Seat> get selectedSeats =>
      _data?.seats.where((s) => _selectedIds.contains(s.id)).toList() ?? [];
  int get total => selectedSeats.length * (_data?.basePriceCop ?? 0);

  bool isSelected(Seat seat) => _selectedIds.contains(seat.id);

  Future<void> load(int showtimeId) async {
    _showtimeId = showtimeId;
    _loading = true;
    _error = null;
    _selectedIds.clear();
    notifyListeners();

    try {
      _data = await _api.getShowtimeSeats(showtimeId);
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'La respuesta del servidor no tiene el formato esperado';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> reload() => load(_showtimeId!);

  /// Marca o desmarca una silla. Devuelve false si no se pudo (ocupada o límite).
  bool toggle(Seat seat) {
    if (seat.taken) return false;

    if (_selectedIds.contains(seat.id)) {
      _selectedIds.remove(seat.id);
    } else {
      if (_selectedIds.length >= maxSeats) return false;
      _selectedIds.add(seat.id);
    }
    notifyListeners();
    return true;
  }
}

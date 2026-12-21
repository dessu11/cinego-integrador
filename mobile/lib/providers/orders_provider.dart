import 'package:flutter/foundation.dart';

import '../models/order.dart';
import '../services/api_service.dart';

class OrdersProvider extends ChangeNotifier {
  OrdersProvider(this._api);

  final ApiService _api;

  List<Order> _orders = [];
  bool _loading = false; // cargando el historial
  bool _busy = false; // reservando o pagando
  String? _error;
  int? _errorStatus;

  List<Order> get orders => _orders;
  bool get loading => _loading;
  bool get busy => _busy;
  String? get error => _error;
  int? get errorStatus => _errorStatus;

  Future<void> loadMyOrders() async {
    _orders = [];
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _orders = await _api.getMyOrders();
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'La respuesta del servidor no tiene el formato esperado';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Reserva las sillas. Devuelve null si falló (el motivo queda en [error]).
  Future<Order?> createOrder(int showtimeId, List<int> seatIds) =>
      _run(() => _api.createOrder(showtimeId, seatIds));

  /// Pago simulado. Devuelve null si falló (el motivo queda en [error]).
  Future<Order?> pay(int orderId, String method, {String? cardNumber}) =>
      _run(() => _api.payOrder(orderId, method, cardNumber: cardNumber));

  /// Libera las sillas de una orden pendiente. Si falla no importa: el
  /// servidor igual la libera solo cuando vence.
  Future<void> cancelOrder(int orderId) async {
    try {
      await _api.cancelOrder(orderId);
    } catch (_) {}
  }

  Future<Order?> _run(Future<Order> Function() action) async {
    _busy = true;
    _error = null;
    _errorStatus = null;
    notifyListeners();

    try {
      return await action();
    } on ApiException catch (e) {
      _error = e.message;
      _errorStatus = e.statusCode;
      return null;
    } catch (_) {
      _error = 'La respuesta del servidor no tiene el formato esperado';
      return null;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}

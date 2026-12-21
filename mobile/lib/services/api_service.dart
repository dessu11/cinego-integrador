import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform, SocketException;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import '../models/movie.dart';
import '../models/order.dart';
import '../models/seat.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

class ApiService {
  /// Lo asigna AuthProvider al iniciar sesión; se envía en cada petición.
  String? token;

  static String get baseUrl {
    if (!kIsWeb && Platform.isAndroid) return 'http://10.0.2.2:3000';
    return 'http://localhost:3000';
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  // Punto único de salida: maneja errores de red, timeout y mensajes del backend.
  Future<dynamic> _send(Future<http.Response> Function() call) async {
    try {
      final response = await call().timeout(const Duration(seconds: 10));
      final body = response.body.isEmpty ? null : jsonDecode(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return body;
      }
      throw ApiException(_extractMessage(body), response.statusCode);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('El servidor tardó demasiado en responder');
    } on SocketException {
      throw ApiException('No se pudo conectar con el servidor');
    } on http.ClientException {
      throw ApiException('No se pudo conectar con el servidor');
    }
  }

  String _extractMessage(dynamic body) {
    if (body is Map && body['message'] != null) {
      final message = body['message'];
      // class-validator devuelve una lista de mensajes
      return message is List ? message.join('\n') : message.toString();
    }
    return 'Ocurrió un error inesperado';
  }

  // ───── Auth ─────

  Future<Map<String, dynamic>> login(String email, String password) async {
    final data = await _send(() => http.post(
          Uri.parse('$baseUrl/auth/login'),
          headers: _headers,
          body: jsonEncode({'email': email, 'password': password}),
        ));
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> register(
    String name,
    String email,
    String password,
  ) async {
    final data = await _send(() => http.post(
          Uri.parse('$baseUrl/auth/register'),
          headers: _headers,
          body: jsonEncode({'name': name, 'email': email, 'password': password}),
        ));
    return data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> me() async {
    final data = await _send(
      () => http.get(Uri.parse('$baseUrl/auth/me'), headers: _headers),
    );
    return data as Map<String, dynamic>;
  }

  // ───── Cartelera y sillas ─────

  Future<List<Movie>> getMovies() async {
    final data = await _send(
      () => http.get(Uri.parse('$baseUrl/movies'), headers: _headers),
    );
    return (data as List)
        .map((item) => Movie.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<ShowtimeSeats> getShowtimeSeats(int showtimeId) async {
    final data = await _send(
      () => http.get(
        Uri.parse('$baseUrl/showtimes/$showtimeId/seats'),
        headers: _headers,
      ),
    );
    return ShowtimeSeats.fromJson(data as Map<String, dynamic>);
  }

  // ───── Órdenes ─────

  Future<Order> createOrder(int showtimeId, List<int> seatIds) async {
    final data = await _send(() => http.post(
          Uri.parse('$baseUrl/orders'),
          headers: _headers,
          body: jsonEncode({'showtimeId': showtimeId, 'seatIds': seatIds}),
        ));
    return Order.fromJson(data as Map<String, dynamic>);
  }

  Future<Order> payOrder(
    int orderId,
    String method, {
    String? cardNumber,
  }) async {
    final data = await _send(() => http.post(
          Uri.parse('$baseUrl/orders/$orderId/pay'),
          headers: _headers,
          body: jsonEncode({
            'method': method,
            'cardNumber': ?cardNumber,
          }),
        ));
    return Order.fromJson(data as Map<String, dynamic>);
  }

  Future<void> cancelOrder(int orderId) async {
    await _send(() => http.post(
          Uri.parse('$baseUrl/orders/$orderId/cancel'),
          headers: _headers,
        ));
  }

  Future<List<Order>> getMyOrders() async {
    final data = await _send(
      () => http.get(Uri.parse('$baseUrl/orders/me'), headers: _headers),
    );
    return (data as List)
        .map((item) => Order.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}

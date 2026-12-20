import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform, SocketException;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

import '../models/movie.dart';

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

  Future<List<Movie>> getMovies() async {
    final data = await _send(
      () => http.get(Uri.parse('$baseUrl/movies'), headers: _headers),
    );
    return (data as List)
        .map((item) => Movie.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}

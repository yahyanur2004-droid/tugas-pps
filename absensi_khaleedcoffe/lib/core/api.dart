import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class Api extends ChangeNotifier {
  Api({http.Client? client}) : _client = client ?? http.Client();

  static Api instance = Api();
  static const _url = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://127.0.0.1:8080/api.php',
  );
  final http.Client _client;
  String? _token;
  String? _peran;

  bool get masuk => _token != null;
  bool get admin => _peran == 'admin';

  Future<void> login(String username, String password) async {
    final response = await request(
      'login',
      data: {'username': username, 'password': password},
    );
    final token = response['token'];
    if (token is! String || !RegExp(r'^[a-f0-9]{64}$').hasMatch(token)) {
      throw const ApiException('Respons login server tidak valid.');
    }
    _token = token;
    _peran = response['peran'] is String ? response['peran'] as String : null;
    notifyListeners();
  }

  Future<String> mintaOtp(String email) async {
    final response = await request('lupa_sandi', data: {'email': email});
    return response['message'] is String
        ? response['message'] as String
        : 'Kode OTP telah dikirim.';
  }

  Future<String> resetSandi(String email, String kode, String password) async {
    final response = await request(
      'reset_sandi',
      data: {'email': email, 'kode': kode, 'password': password},
    );
    return response['message'] is String
        ? response['message'] as String
        : 'Kata sandi berhasil diubah.';
  }

  Future<void> logout() async {
    await request('logout', data: {});
    _token = null;
    _peran = null;
    notifyListeners();
  }

  Future<Map<String, dynamic>> request(
    String route, {
    Map<String, dynamic>? data,
  }) async {
    final base = Uri.tryParse(_url);
    if (base == null ||
        !base.hasAuthority ||
        (base.scheme != 'http' && base.scheme != 'https') ||
        (kReleaseMode && base.scheme != 'https')) {
      throw const ApiException(
        'API_URL tidak valid. Aplikasi release harus menggunakan HTTPS.',
      );
    }
    final uri = base.replace(
      queryParameters: {...base.queryParameters, 'route': route},
    );
    final headers = <String, String>{
      'Accept': 'application/json',
      if (data != null) 'Content-Type': 'application/json',
      if (_token != null) 'Authorization': 'Bearer $_token',
    };
    try {
      final request = http.Request(data == null ? 'GET' : 'POST', uri)
        ..headers.addAll(headers)
        ..followRedirects = false;
      if (data != null) request.body = jsonEncode(data);
      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 15));
      if (response.statusCode >= 300 && response.statusCode < 400) {
        throw const ApiException(
          'Server mengalihkan permintaan. Periksa API_URL agar langsung menuju API HTTPS.',
        );
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const ApiException('Respons server tidak valid.');
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        if (response.statusCode == 401 && _token != null) {
          _token = null;
          _peran = null;
          notifyListeners();
        }
        throw ApiException(
          decoded['error'] is String
              ? decoded['error'] as String
              : 'Server menolak permintaan (${response.statusCode}).',
        );
      }
      return decoded;
    } on TimeoutException {
      throw const ApiException('Server tidak merespons. Coba lagi.');
    } on http.ClientException {
      throw const ApiException('Tidak dapat terhubung ke server.');
    } on FormatException {
      throw const ApiException('Respons server bukan JSON yang valid.');
    }
  }
}

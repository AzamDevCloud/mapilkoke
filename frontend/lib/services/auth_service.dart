import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_client.dart';
import '../models/app_user.dart';

class AuthService {
  static Future<AppUser?> restoreSession() async {
    final preferences = await SharedPreferences.getInstance();
    final token = preferences.getString('jwt_token');
    final encodedUser = preferences.getString('current_user');
    if (token == null || encodedUser == null) return null;
    try {
      return AppUser.fromJson(jsonDecode(encodedUser) as Map<String, dynamic>);
    } on FormatException {
      await preferences.remove('jwt_token');
      await preferences.remove('current_user');
      return null;
    }
  }

  static Future<AppUser> login(String email, String password) async {
    final response = await ApiClient.dio.post(
      '/auth/login',
      data: {'email': email, 'password': password},
    );
    final data = response.data as Map<String, dynamic>;
    final token = data['token']?.toString();
    final user = AppUser.fromJson(data['user'] as Map<String, dynamic>);
    if (token == null || token.isEmpty) {
      throw const FormatException('Token autentikasi tidak ditemukan.');
    }
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('jwt_token', token);
    await preferences.setString('current_user', jsonEncode(user.toJson()));
    return user;
  }

  static Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    await ApiClient.dio.post(
      '/auth/register',
      data: {'nama': name, 'email': email, 'password': password},
    );
  }

  static Future<void> logout() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove('jwt_token');
    await preferences.remove('current_user');
  }

  static String errorMessage(Object error) {
    if (error is DioException) {
      final response = error.response?.data;
      if (response is Map && response['message'] != null) {
        return response['message'].toString();
      }
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout) {
        return 'Tidak dapat terhubung ke server. Pastikan backend berjalan.';
      }
      return error.message ?? 'Permintaan gagal. Coba lagi.';
    }
    if (error is FormatException) return error.message;
    return 'Terjadi kesalahan. Coba lagi.';
  }
}

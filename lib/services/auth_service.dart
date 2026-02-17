import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'https://sistema.dimecom.mx/api',
      headers: {
        'Accept': 'application/json',
      },
    ),
  );

  /// LOGIN
  Future<bool> login(String username, String password) async {
    try {
      final response = await _dio.post(
        '/login',
        data: {
          'username': username,
          'password': password,
        },
      );

      final token = response.data['token'];
      final user = response.data['user'];

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', token);
      await prefs.setInt('user_id', user['id']);
      await prefs.setString('user_name', user['name']);

      return true;
    } catch (e) {
      if (e is DioException) {
        print('ERROR LOGIN: ${e.response?.statusCode}');
        print(e.response?.data);
      }
      return false;
    }
  }

  /// LOGOUT
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  /// VALIDAR SESIÓN
  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token') != null;
  }

  /// OBTENER NOMBRE
  Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_name');
  }
}

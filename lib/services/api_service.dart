import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'https://sistema.dimecom.mx/api',
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );

  /// =========================
  /// LOGIN
  /// =========================
  Future<bool> login(String username, String password) async {
    try {
      final response = await _dio.post(
        '/login',
        data: {
          'username': username,
          'password': password,
        },
      );

      // 🔍 Validar estructura
      if (response.statusCode == 200 &&
          response.data != null &&
          response.data['token'] != null &&
          response.data['user'] != null) {

        final token = response.data['token'];
        final user = response.data['user'];

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('token', token.toString());
        await prefs.setInt('user_id', user['id']);
        await prefs.setString('user_name', user['name']);

        return true;
      } else {
        print("LOGIN ERROR: Respuesta inesperada");
        print(response.data);
        return false;
      }

    } on DioException catch (e) {
      if (e.response != null) {
        print('LOGIN ERROR STATUS: ${e.response?.statusCode}');
        print('LOGIN ERROR DATA: ${e.response?.data}');
      } else {
        print('LOGIN ERROR CONEXION: ${e.message}');
      }
      rethrow; // 👈 IMPORTANTE: ahora sí lanza el error real
    } catch (e) {
      print("LOGIN ERROR GENERAL: $e");
      rethrow;
    }
  }

  /// =========================
  /// TOKEN
  /// =========================
  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  /// =========================
  /// USUARIO
  /// =========================
  Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_name');
  }

  /// =========================
  /// DIO CON TOKEN
  /// =========================
  Future<Dio> dioWithToken() async {
    final token = await getToken();

    return Dio(
      BaseOptions(
        baseUrl: 'https://sistema.dimecom.mx/api',
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
      ),
    );
  }

  /// =========================
  /// CLIENTES
  /// =========================
  Future<List<Map<String, dynamic>>> obtenerClientes() async {
    try {
      final dio = await dioWithToken();
      final response = await dio.get('/clientes');

      final List lista = response.data['clientes'];

      return lista
          .map<Map<String, dynamic>>(
            (e) => Map<String, dynamic>.from(e),
          )
          .toList();

    } on DioException catch (e) {
      print('CLIENTES ERROR: ${e.response?.statusCode}');
      print(e.response?.data);
      throw Exception('No se pudieron cargar los clientes');
    }
  }

  /// =========================
  /// COBRANZA
  /// =========================
  Future<List<Map<String, dynamic>>> obtenerCobranza(
    int clienteId,
    String fecha,
  ) async {
    try {
      final dio = await dioWithToken();
      final response = await dio.get(
        '/cobranza',
        queryParameters: {
          'cliente_id': clienteId,
          'fecha': fecha,
        },
      );

      final List lista = response.data['recibo'];

      return lista
          .map<Map<String, dynamic>>(
            (e) => Map<String, dynamic>.from(e),
          )
          .toList();

    } on DioException catch (e) {
      print('COBRANZA ERROR: ${e.response?.statusCode}');
      print(e.response?.data);
      throw Exception('Error al consultar la cobranza');
    }
  }

  /// =========================
  /// LOGOUT
  /// =========================
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}

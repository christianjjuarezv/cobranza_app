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

      final token = response.data['token'];
      final user = response.data['user'];

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', token);
      await prefs.setInt('user_id', user['id']);
      await prefs.setString('user_name', user['name']);

      return true;
    } catch (e) {
      if (e is DioException) {
        print('LOGIN ERROR: ${e.response?.statusCode}');
        print(e.response?.data);
      }
      return false;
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
      ),
    );
  }

  /// =========================
  /// CLIENTES  ✅ CORREGIDO
  /// =========================
  Future<List<Map<String, dynamic>>> obtenerClientes() async {
    try {
      final dio = await dioWithToken();
      final response = await dio.get('/clientes');

      // 👇 RESPUESTA REAL: { "clientes": [...] }
      final List lista = response.data['clientes'];

      return lista
          .map<Map<String, dynamic>>(
            (e) => Map<String, dynamic>.from(e),
          )
          .toList();
    } catch (e) {
      if (e is DioException) {
        print('CLIENTES ERROR: ${e.response?.statusCode}');
        print(e.response?.data);
      }
      throw Exception('No se pudieron cargar los clientes');
    }
  }

  /// =========================
  /// COBRANZA POR CLIENTE Y FECHA ✅ CORREGIDO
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

      // 👇 RESPUESTA REAL: { "recibo": [...] }
      final List lista = response.data['recibo'];

      return lista
          .map<Map<String, dynamic>>(
            (e) => Map<String, dynamic>.from(e),
          )
          .toList();
    } catch (e) {
      if (e is DioException) {
        print('COBRANZA ERROR: ${e.response?.statusCode}');
        print(e.response?.data);
      }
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

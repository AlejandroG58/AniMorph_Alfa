import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:animorph_app/models/anime_image.dart';

class ApiService {
  static const String baseUrl = 'http://10.0.2.2:8000/api';
  // Si usas el emulador Android, usa: 'http://10.0.2.2:8000/api'

  static Future<Map<String, dynamic>> register(
      String email, String password) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/register'),
            headers: {'Content-Type': 'application/json'},
            body: json.encode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (response.body.isEmpty) return <String, dynamic>{};
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception(
            'Error al registrar (${response.statusCode}): ${response.body}');
      }
    } on SocketException {
      throw Exception('No hay conexión a Internet');
    } on FormatException {
      throw Exception('Respuesta inválida del servidor');
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  static Future<Map<String, dynamic>> login(
      String email, String password) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/login'),
            headers: {'Content-Type': 'application/json'},
            body: json.encode({'email': email, 'password': password}),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (response.body.isEmpty) return <String, dynamic>{};
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        throw Exception(
            'Credenciales inválidas (${response.statusCode}): ${response.body}');
      }
    } on SocketException {
      throw Exception('No hay conexión a Internet');
    } on FormatException {
      throw Exception('Respuesta inválida del servidor');
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  // Agregado: helper para decodificar cuerpo de respuesta de forma segura
  static dynamic _safeDecodeBody(String body) {
    if (body.isEmpty) return null;
    return json.decode(body);
  }

  static Future<AnimeImage> transformImage(
    File imageFile,
    String style,
    String token,
  ) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/transform?style=$style'),
      );

      request.headers['Authorization'] = 'Bearer $token';
      request.files
          .add(await http.MultipartFile.fromPath('file', imageFile.path));

      // Agregado timeout en el envío del multipart
      var streamedResponse =
          await request.send().timeout(const Duration(seconds: 30));
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = _safeDecodeBody(response.body);
        if (decoded == null) {
          throw Exception('Respuesta vacía del servidor al transformar imagen');
        }
        return AnimeImage.fromJson(decoded);
      } else {
        throw Exception(
            'Error al transformar imagen (${response.statusCode}): ${response.body}');
      }
    } on SocketException {
      throw Exception('No hay conexión a Internet');
    } on FormatException {
      throw Exception('Respuesta inválida del servidor');
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  static Future<List<AnimeImage>> getHistory(String token) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/history'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        if (response.body.isEmpty) return <AnimeImage>[];
        List<dynamic> data = json.decode(response.body);
        return data.map((json) => AnimeImage.fromJson(json)).toList();
      } else {
        throw Exception(
            'Error al obtener historial (${response.statusCode}): ${response.body}');
      }
    } on SocketException {
      throw Exception('No hay conexión a Internet');
    } on FormatException {
      throw Exception('Respuesta inválida del servidor');
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  static Future<void> deleteImage(int imageId, String token) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/images/$imageId'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 15));

      // Aceptar 200, 202 o 204 como éxito
      if (response.statusCode != 200 &&
          response.statusCode != 202 &&
          response.statusCode != 204) {
        throw Exception(
            'Error al eliminar imagen (${response.statusCode}): ${response.body}');
      }
    } on SocketException {
      throw Exception('No hay conexión a Internet');
    } catch (e) {
      throw Exception(e.toString());
    }
  }
}

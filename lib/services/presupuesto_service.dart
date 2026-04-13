import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/presupuesto_model.dart';

class TasaConfig {
  final double tasaDolar;
  TasaConfig({required this.tasaDolar});

  factory TasaConfig.fromJson(Map<String, dynamic> json) {
    return TasaConfig(
      tasaDolar: (json['tasa_dolar'] as num?)?.toDouble() ?? 36.50,
    );
  }
}

class PresupuestoService {
  final String baseUrl = "https://quotesys-backend.onrender.com";

  // Función interna para decodificar de forma segura con UTF-8
  // Esto previene que textos como el sub-concepto se rompan o lleguen vacíos
  dynamic _decodeData(http.Response response) {
    return json.decode(utf8.decode(response.bodyBytes));
  }

  Future<TasaConfig> obtenerTasaConfig() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/api/config/tasa'));
      if (response.statusCode == 200) {
        return TasaConfig.fromJson(_decodeData(response));
      }
      return TasaConfig(tasaDolar: 36.50);
    } catch (e) {
      print("Error obteniendo tasa: $e");
      return TasaConfig(tasaDolar: 36.50);
    }
  }

  Future<List<Presupuesto>> getAll() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/api/presupuestos/'));
      if (response.statusCode == 200) {
        List<dynamic> data = _decodeData(response);
        return data.map((json) => Presupuesto.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      print("Error en getAll: $e");
      return [];
    }
  }

  Future<List<Presupuesto>> getByCliente(int clienteId) async {
    try {
      // Se agregó el slash final para consistencia con los endpoints de FastAPI
      final response = await http.get(
        Uri.parse('$baseUrl/api/clientes/$clienteId/presupuestos/'),
      );
      
      if (response.statusCode == 200) {
        List<dynamic> data = _decodeData(response);
        return data.map((json) => Presupuesto.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      print("Error en getByCliente: $e");
      return [];
    }
  }

  Future<bool> crear(Presupuesto p) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/presupuestos/'),
        headers: {"Content-Type": "application/json"},
        body: json.encode(p.toJson()),
      );
      // Soporta tanto 200 OK como 201 Created de FastAPI
      return response.statusCode == 201 || response.statusCode == 200;
    } catch (e) {
      print("Error al crear presupuesto: $e");
      return false;
    }
  }

  Future<bool> actualizarEstado(int id, String nuevoEstado) async {
    final url = Uri.parse('$baseUrl/api/presupuestos/$id/estado/');
    final headers = {"Content-Type": "application/json"};
    final body = json.encode({"estado": nuevoEstado});

    try {
      // Intentar PUT primero (estándar)
      var response = await http.put(url, headers: headers, body: body);

      // Si el servidor responde 405 (Method Not Allowed), intentar con PATCH
      if (response.statusCode == 405) {
        response = await http.patch(url, headers: headers, body: body);
      }

      if (response.statusCode == 200) {
        return true;
      } else {
        print("Error status: ${response.statusCode} - ${response.body}");
        return false;
      }
    } catch (e) {
      print("Error en actualizarEstado: $e");
      return false;
    }
  }
}
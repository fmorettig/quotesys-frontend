import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/factura_model.dart';

class FacturaService {
  // CORRECCIÓN: Usamos la IP de tu red local para que el celular encuentre el backend
  final String baseUrl = "https://quotesys-backend.onrender.com/api";

  // Buscar factura específica por el ID del presupuesto
  Future<Factura?> getFacturaByPresupuestoId(int presupuestoId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/facturas/presupuesto/$presupuestoId'),
      );

      if (response.statusCode == 200) {
        return Factura.fromJson(jsonDecode(response.body));
      } else {
        print("No se encontró factura para el presupuesto $presupuestoId");
        return null;
      }
    } catch (e) {
      print("Error de red al buscar factura: $e");
      return null;
    }
  }

  // Crear factura a partir de un presupuesto aprobado
  Future<Factura?> generarFactura(int presupuestoId) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/facturas/generar/$presupuestoId'),
      );

      if (response.statusCode == 200) {
        return Factura.fromJson(jsonDecode(response.body));
      } else {
        print("Error en API al generar: ${response.body}");
        return null;
      }
    } catch (e) {
      // Este print te dirá exactamente qué pasó si se vuelve a colgar
      print("Excepción de red en generarFactura: $e");
      return null;
    }
  }

  // Obtener historial de facturas de un cliente
  Future<List<Factura>> obtenerFacturasCliente(int clienteId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/clientes/$clienteId/facturas'),
      );

      if (response.statusCode == 200) {
        List<dynamic> body = jsonDecode(response.body);
        return body.map((json) => Factura.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      print("Error de red en historial: $e");
      return [];
    }
  }
}
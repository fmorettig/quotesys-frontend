import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/cliente_model.dart';

class ClienteService {
  final String urlBase = "https://quotesys-backend.onrender.com/clientes";

  Future<List<Cliente>> getAll() async {
    try {
      final response = await http.get(Uri.parse("$urlBase/"));
      if (response.statusCode == 200) {
        List<dynamic> body = json.decode(response.body);
        return body.map((item) => Cliente.fromJson(item)).toList();
      }
      return [];
    } catch (e) { return []; }
  }

  Future<bool> save(Cliente cliente, {int? id}) async {
    try {
      final String fullUrl = id == null ? "$urlBase/" : "$urlBase/$id";
      final response = id == null 
        ? await http.post(Uri.parse(fullUrl), 
            headers: {"Content-Type": "application/json"}, 
            body: jsonEncode(cliente.toJson()))
        : await http.put(Uri.parse(fullUrl), 
            headers: {"Content-Type": "application/json"}, 
            body: jsonEncode(cliente.toJson()));
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) { return false; }
  }

  Future<bool> delete(int id) async {
    try {
      final response = await http.delete(Uri.parse("$urlBase/$id"));
      return response.statusCode == 200;
    } catch (e) { return false; }
  }
}
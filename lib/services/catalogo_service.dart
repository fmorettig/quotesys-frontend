import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/catalogo_model.dart'; // <--- Importa tu modelo

class CatalogoService {
  final String urlBase = "https://quotesys-backend.onrender.com/catalogo";

  Future<List<CatalogoItem>> getAll() async {
    try {
      final response = await http.get(Uri.parse("$urlBase/"));
      if (response.statusCode == 200) {
        List<dynamic> body = json.decode(response.body);
        return body.map((item) => CatalogoItem.fromJson(item)).toList();
      }
      return [];
    } catch (e) { return []; }
  }

  Future<bool> save(CatalogoItem item, {int? id}) async {
    try {
      final String fullUrl = id == null ? "$urlBase/" : "$urlBase/$id";
      final response = id == null 
        ? await http.post(Uri.parse(fullUrl), headers: {"Content-Type": "application/json"}, body: jsonEncode(item.toJson()))
        : await http.put(Uri.parse(fullUrl), headers: {"Content-Type": "application/json"}, body: jsonEncode(item.toJson()));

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
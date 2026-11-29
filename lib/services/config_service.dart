import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ConfigService {
  static const String baseUrl = "https://quotesys-backend.vercel.app";

  static final ValueNotifier<double> tasaNotifier = ValueNotifier<double>(1.0);
  static final ValueNotifier<bool> cargandoTasa = ValueNotifier<bool>(true);
  static final ValueNotifier<int> presupuestosVersion = ValueNotifier<int>(0);

  static String usuarioActualNombre = "Usuario";

  static double get tasaActual => tasaNotifier.value;

  static void notificarCambioPresupuestos() {
    presupuestosVersion.value++;
  }

  static Future<double> cargarTasa() async {
    try {
      final res = await http
          .get(Uri.parse("$baseUrl/config/tasa"))
          .timeout(const Duration(seconds: 5));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final double nuevaTasa = (data['tasa_dolar'] as num).toDouble();
        tasaNotifier.value = nuevaTasa;
        cargandoTasa.value = false;
        return nuevaTasa;
      }
    } catch (e) {
      debugPrint("Error obteniendo tasa: $e");
    }
    cargandoTasa.value = false;
    return tasaNotifier.value;
  }

  static Future<bool> actualizarTasa(double nuevaTasa) async {
    final res = await http.post(
      Uri.parse("$baseUrl/config/tasa"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"tasa_dolar": nuevaTasa}),
    );

    if (res.statusCode == 200) {
      tasaNotifier.value = nuevaTasa;
      cargandoTasa.value = false;
      return true;
    }
    return false;
  }
}
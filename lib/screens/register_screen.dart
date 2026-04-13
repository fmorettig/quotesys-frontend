import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _usuarioController = TextEditingController();
  final TextEditingController _passController = TextEditingController();
  
  bool _isLoading = false;
  bool _obscureText = true;

  Future<void> _registrarUsuario() async {
    final nombre = _nombreController.text.trim();
    final usuario = _usuarioController.text.trim();
    final password = _passController.text.trim();

    // Validaciones básicas de frontend
    if (nombre.isEmpty || usuario.isEmpty || password.isEmpty) {
      _mostrarError("Por favor, completa todos los datos");
      return;
    }

    if (password.length < 6) {
      _mostrarError("La contraseña debe tener al menos 6 caracteres");
      return;
    }

    if (usuario.length < 3) {
      _mostrarError("El usuario debe tener al menos 3 caracteres");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final url = Uri.parse('https://quotesys-backend.onrender.com/api/auth/register');
      
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nombre': nombre,
          'usuario': usuario,
          'contrasena': password, // Coincide exactamente con el Schema de Python
        }),
      ).timeout(const Duration(seconds: 10));

      if (!mounted) return;

      if (response.statusCode == 201 || response.statusCode == 200) {
        _mostrarExito("¡Cuenta creada exitosamente!");
        Navigator.pop(context); 
      } else {
        // Capturamos el error detallado de FastAPI
        final errorData = jsonDecode(response.body);
        String mensajeError = "Error al registrar";
        
        if (errorData['detail'] is String) {
          mensajeError = errorData['detail'];
        } else if (errorData['message'] != null) {
          mensajeError = errorData['message'];
        }
        
        _mostrarError(mensajeError);
      }
    } catch (e) {
      _mostrarError("Error de conexión: Revisa si el servidor está activo");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje), 
        backgroundColor: Colors.redAccent, 
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _mostrarExito(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje), 
        backgroundColor: const Color(0xFF00E676), 
        behavior: SnackBarBehavior.floating
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0E11),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Column(
              children: [
                const Text(
                  "Crear Cuenta",
                  style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                const Text(
                  "Únete a QuoteSys para gestionar tus presupuestos", 
                  style: TextStyle(color: Colors.blueGrey, fontSize: 14), 
                  textAlign: TextAlign.center
                ),
                
                const SizedBox(height: 40),

                _buildField("Nombre Completo", _nombreController, Icons.badge_outlined),
                const SizedBox(height: 20),
                _buildField("Usuario", _usuarioController, Icons.person_outline),
                const SizedBox(height: 20),
                _buildField("Contraseña", _passController, Icons.lock_outline, isPass: true),

                const SizedBox(height: 40),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _registrarUsuario,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF03A9F4),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      elevation: 5,
                    ),
                    child: _isLoading 
                      ? const SizedBox(
                          height: 20, 
                          width: 20, 
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                        ) 
                      : const Text("REGISTRARME", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField(String label, TextEditingController ctrl, IconData icon, {bool isPass = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 14)),
        const SizedBox(height: 8),
        TextField(
          controller: ctrl,
          obscureText: isPass ? _obscureText : false,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFF16191E),
            prefixIcon: Icon(icon, color: Colors.blueGrey),
            suffixIcon: isPass ? IconButton(
              icon: Icon(_obscureText ? Icons.visibility_off : Icons.visibility, color: Colors.blueGrey),
              onPressed: () => setState(() => _obscureText = !_obscureText),
            ) : null,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15), 
              borderSide: const BorderSide(color: Color(0xFF03A9F4), width: 1.5)
            ),
          ),
        ),
      ],
    );
  }
}
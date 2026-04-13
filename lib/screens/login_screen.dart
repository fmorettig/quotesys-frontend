import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _usuarioController = TextEditingController();
  final TextEditingController _passController = TextEditingController();

  bool _isLoading = false;
  bool _obscureText = true;

  Future<void> _iniciarSesion() async {
    final usuario = _usuarioController.text.trim();
    final password = _passController.text.trim();

    if (usuario.isEmpty || password.isEmpty) {
      _mostrarError("Por favor, llena todos los campos");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final url = Uri.parse('https://quotesys-backend.onrender.com/api/auth/login');

      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'usuario': usuario, 'contrasena': password}),
          )
          .timeout(const Duration(seconds: 10));

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        Navigator.pushReplacementNamed(
          context,
          '/',
          arguments: {
            'nombre': data['nombre'],
            'usuario': data['usuario'] ?? usuario,
            'id': data['id'],
          },
        );
      } else {
        _mostrarError("Usuario o contraseña incorrectos");
      }
    } catch (e) {
      _mostrarError("Error de conexión. Verifica el servidor.");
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0E11),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Hero(
                  tag: 'logo',
                  child: Image.asset('assets/icono.png', height: 120),
                ),
                const SizedBox(height: 15),
                const Text(
                  "QuoteSys",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 35,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),
                const Text(
                  "Sistema de Cotizaciones",
                  style: TextStyle(color: Colors.blueGrey, fontSize: 14),
                ),
                const SizedBox(height: 50),

                _buildTextField(
                  label: "Usuario",
                  controller: _usuarioController,
                  icon: Icons.person_outline,
                ),
                const SizedBox(height: 20),

                _buildTextField(
                  label: "Contraseña",
                  controller: _passController,
                  icon: Icons.lock_outline,
                  isPassword: true,
                  obscureText: _obscureText,
                  onSuffixIconPressed: () {
                    setState(() => _obscureText = !_obscureText);
                  },
                ),

                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {},
                    child: const Text(
                      "¿Olvidaste tu contraseña?",
                      style: TextStyle(color: Color(0xFF03A9F4)),
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _iniciarSesion,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF03A9F4),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.withOpacity(0.3),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      elevation: 5,
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            "INICIAR SESIÓN",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 40),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      "¿No tienes cuenta? ",
                      style: TextStyle(color: Colors.grey),
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.pushNamed(context, '/register');
                      },
                      child: const Text(
                        "Regístrate",
                        style: TextStyle(
                          color: Color(0xFF03A9F4),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 15),
                const Text(
                  "By: Filippo Moretti",
                  style: TextStyle(
                    color: Colors.blueGrey,
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    letterSpacing: 0.5,
                  ),
                ),

                const SizedBox(height: 25),
                
                // --- SECCIÓN DE REDES SOCIALES ---
                /*Row(
                 mainAxisAlignment: MainAxisAlignment.center,
                 children: [
                    _buildSocialIcon(
                      icon: Icons.language_rounded,
                      onTap: () => _abrirUrl('https://www.ejemplo.com'),
                    ),
                    const SizedBox(width: 20),
                    _buildSocialIcon(
                      icon: Icons.camera_alt_outlined,
                      onTap: () => _abrirUrl('https://www.instagram.com/filippomorettig'),
                    ),
                    const SizedBox(width: 20),
                    _buildSocialIcon(
                      icon: Icons.chat_bubble_outline_rounded,
                      onTap: () => _abrirUrl('https://wa.me/04145045002'),
                    ),
                  ],
                ),*/
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Widget para los botones de redes sociales
  Future<void> _abrirUrl(String urlString) async {
    final uri = Uri.parse(urlString);
    if (!await canLaunchUrl(uri)) {
      _mostrarError('No se pudo abrir el enlace.');
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Widget _buildSocialIcon({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withOpacity(0.05)),
          color: const Color(0xFF16191E),
        ),
        child: Icon(
          icon,
          color: Colors.blueGrey.withOpacity(0.8),
          size: 20,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    bool isPassword = false,
    bool obscureText = false,
    VoidCallback? onSuffixIconPressed,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 14),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: obscureText,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFF16191E),
            prefixIcon: Icon(icon, color: Colors.blueGrey),
            suffixIcon: isPassword
                ? IconButton(
                    icon: Icon(
                      obscureText ? Icons.visibility_off : Icons.visibility,
                      color: Colors.blueGrey,
                    ),
                    onPressed: onSuffixIconPressed,
                  )
                : null,
            contentPadding: const EdgeInsets.symmetric(vertical: 18),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(
                color: Color(0xFF03A9F4),
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
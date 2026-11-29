import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/config_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _usuarioController = TextEditingController();
  final TextEditingController _passController = TextEditingController();
  final LocalAuthentication _auth = LocalAuthentication();

  bool _isLoading = false;
  bool _obscureText = true;

  // Estado para inicio biométrico (solo móvil)
  bool _biometriaDisponible = false;
  String? _savedNombre;
  String? _savedUsuario;
  int? _savedId;

  @override
  void initState() {
    super.initState();
    _verificarBiometria();
  }

  @override
  void dispose() {
    _usuarioController.dispose();
    _passController.dispose();
    super.dispose();
  }

  Future<void> _verificarBiometria() async {
    if (kIsWeb) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final savedId = prefs.getInt('user_id');
      final savedNombre = prefs.getString('user_nombre');
      final savedUsuario = prefs.getString('user_usuario');

      if (savedId == null || savedNombre == null || savedUsuario == null) {
        return;
      }

      final bool canCheck = await _auth.canCheckBiometrics;
      final bool supported = await _auth.isDeviceSupported();

      if ((canCheck || supported) && mounted) {
        setState(() {
          _biometriaDisponible = true;
          _savedId = savedId;
          _savedNombre = savedNombre;
          _savedUsuario = savedUsuario;
        });
      }
    } catch (e) {
      debugPrint("Biometría no disponible: $e");
    }
  }

  Future<void> _iniciarConBiometria() async {
    try {
      final bool autenticado = await _auth.authenticate(
        localizedReason: 'Verifica tu identidad para ingresar a QuoteSys',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );

      if (autenticado && mounted && _savedId != null) {
        Navigator.pushReplacementNamed(
          context,
          '/',
          arguments: {
            'nombre': _savedNombre!,
            'usuario': _savedUsuario!,
            'id': _savedId!,
          },
        );
      }
    } catch (e) {
      _mostrarError("No se pudo verificar la identidad biométrica");
    }
  }

  Future<void> _iniciarSesion() async {
    final usuario = _usuarioController.text.trim();
    final password = _passController.text.trim();

    if (usuario.isEmpty || password.isEmpty) {
      _mostrarError("Por favor, llena todos los campos");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final url = Uri.parse('${ConfigService.baseUrl}/api/auth/login');

      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'usuario': usuario, 'contrasena': password}),
          )
          .timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final String nombreFinal = data['nombre'];
        final String usuarioFinal = data['usuario'] ?? usuario;
        final int idFinal = data['id'];

        // Guardamos la sesión en el teléfono para habilitar huella/rostro
        if (!kIsWeb) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setInt('user_id', idFinal);
          await prefs.setString('user_nombre', nombreFinal);
          await prefs.setString('user_usuario', usuarioFinal);
        }

        if (!mounted) return;

        Navigator.pushReplacementNamed(
          context,
          '/',
          arguments: {
            'nombre': nombreFinal,
            'usuario': usuarioFinal,
            'id': idFinal,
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
                const SizedBox(height: 45),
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
                const SizedBox(height: 30),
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
                    child:
                        _isLoading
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
                if (_biometriaDisponible) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: _isLoading ? null : _iniciarConBiometria,
                      icon: const Icon(
                        Icons.fingerprint_rounded,
                        color: Color(0xFF00E676),
                        size: 26,
                      ),
                      label: Text(
                        "INGRESAR CON HUELLA (${_savedNombre ?? ''})",
                        style: const TextStyle(
                          color: Color(0xFF00E676),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: const Color(0xFF00E676).withOpacity(0.5),
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 35),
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
                const SizedBox(height: 25),
                Column(
                  children: [
                    const Text(
                      "Desarrollado por",
                      style: TextStyle(
                        color: Colors.blueGrey,
                        fontSize: 11,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.92),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Image.asset(
                        'assets/personal_monotipo1.png',
                        height: 22,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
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
            suffixIcon:
                isPassword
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
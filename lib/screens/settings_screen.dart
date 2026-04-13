import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../theme/app_colors.dart';

class SettingsScreen extends StatefulWidget {
  final int usuarioId;
  final String nombreInicial;
  final String usuarioInicial;

  const SettingsScreen({
    super.key,
    required this.usuarioId,
    required this.nombreInicial,
    required this.usuarioInicial,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _tasaCtrl = TextEditingController();
  final TextEditingController _nombreCtrl = TextEditingController();
  final TextEditingController _usuarioCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();
  final TextEditingController _confirmPassCtrl = TextEditingController();
  
  bool _isLoading = true;
  bool _isSavingTasa = false;
  bool _isSavingUser = false;
  bool _obscurePass = true;
  bool _obscureConfirmPass = true;
  bool _finanzasExpanded = true;
  bool _usuarioExpanded = true;

  @override
  void initState() {
    super.initState();
    _nombreCtrl.text = widget.nombreInicial;
    _usuarioCtrl.text = widget.usuarioInicial;
    _loadCurrentConfig();
  }

  @override
  void dispose() {
    _tasaCtrl.dispose();
    _nombreCtrl.dispose();
    _usuarioCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  // --- LÓGICA DE CIERRE DE SESIÓN ---
  void _logout() {
    // Mostramos un diálogo de confirmación para evitar cierres accidentales
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text("Cerrar Sesión", style: TextStyle(color: Colors.white)),
        content: const Text("¿Estás seguro que deseas salir?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("CANCELAR", style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () {
              // Limpiamos el stack y volvemos al login
              Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
            },
            child: const Text("SALIR", style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // --- LÓGICA EXISTENTE ---
  Future<void> _loadCurrentConfig() async {
    try {
      final res = await http.get(Uri.parse("https://quotesys-backend.onrender.com/config/tasa"));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (!mounted) return;
        setState(() {
          _tasaCtrl.text = data['tasa_dolar'].toString();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveConfig() async {
    if (_tasaCtrl.text.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _isSavingTasa = true);
    try {
      double? tasaNum = double.tryParse(_tasaCtrl.text.replaceAll(',', '.'));
      if (tasaNum == null || tasaNum <= 0) throw Exception("Tasa inválida");

      final res = await http.post(
        Uri.parse("https://quotesys-backend.onrender.com/config/tasa"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"tasa_dolar": tasaNum}),
      );

      if (res.statusCode == 200) _mostrarSnackBar("Tasa actualizada", Colors.green);
    } catch (e) {
      _mostrarSnackBar(e.toString(), AppColors.error);
    } finally {
      if (mounted) setState(() => _isSavingTasa = false);
    }
  }

  Future<void> _updateUser() async {
    FocusScope.of(context).unfocus();
    if (_nombreCtrl.text.trim().isEmpty || _usuarioCtrl.text.trim().isEmpty) {
      _mostrarSnackBar("Nombre y usuario son obligatorios", AppColors.error);
      return;
    }

    if (_passCtrl.text.isNotEmpty) {
      if (_confirmPassCtrl.text.isEmpty) {
        _mostrarSnackBar("Confirma la nueva contraseña", AppColors.error);
        return;
      }
      if (_passCtrl.text != _confirmPassCtrl.text) {
        _mostrarSnackBar("Las contraseñas no coinciden", AppColors.error);
        return;
      }
      if (_passCtrl.text.length < 6) {
        _mostrarSnackBar("La contraseña debe tener al menos 6 caracteres", AppColors.error);
        return;
      }
    }

    setState(() => _isSavingUser = true);

    try {
      Map<String, dynamic> body = {
        'nombre': _nombreCtrl.text.trim(),
        'usuario': _usuarioCtrl.text.trim(),
      };
      if (_passCtrl.text.isNotEmpty) body['contrasena'] = _passCtrl.text.trim();

      final res = await http.put(
        Uri.parse("https://quotesys-backend.onrender.com/api/usuarios/${widget.usuarioId}"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(body),
      );

      if (res.statusCode == 200) {
        _mostrarSnackBar("Perfil actualizado correctamente", Colors.green);
        _passCtrl.clear();
        _confirmPassCtrl.clear();
      } else {
        throw Exception("Error al actualizar perfil");
      }
    } catch (e) {
      _mostrarSnackBar(e.toString(), AppColors.error);
    } finally {
      if (mounted) setState(() => _isSavingUser = false);
    }
  }

  void _mostrarSnackBar(String msj, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msj), backgroundColor: color, behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text("CONFIGURACIÓN", style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 2, fontSize: 18, color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
                  _buildTasaCard(),
                  const SizedBox(height: 20),
                  _buildUserCard(),
                  const SizedBox(height: 40),
                  _sectionHeader("SESIÓN"),
                  _buildLogoutButton(),
                  const SizedBox(height: 120),
                ],
              ),
            ),
    );
  }

  // --- WIDGETS DE APOYO ---

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: OutlinedButton.icon(
        onPressed: _logout,
        icon: const Icon(Icons.logout_rounded, color: AppColors.error),
        label: const Text("CERRAR SESIÓN", style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold, letterSpacing: 1)),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: AppColors.error, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Text(
        title,
        style: TextStyle(color: AppColors.primary.withOpacity(0.8), fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1.2),
      ),
    );
  }

  Widget _buildTasaCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: _finanzasExpanded,
          onExpansionChanged: (value) => setState(() => _finanzasExpanded = value),
          tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          collapsedIconColor: Colors.white,
          iconColor: Colors.white,
          backgroundColor: AppColors.surface,
          collapsedBackgroundColor: AppColors.surface,
          title: _buildCardHeader(Icons.currency_exchange, "FINANZAS", "Actualizar tasa BCV"),
          children: [
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _tasaCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.primary, fontSize: 32, fontWeight: FontWeight.bold),
                decoration: _inputDecoration("Bs. "),
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildActionButton("ACTUALIZAR TASA", _isSavingTasa, _saveConfig, const Color(0xFF00E676)),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildUserCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: _usuarioExpanded,
          onExpansionChanged: (value) => setState(() => _usuarioExpanded = value),
          tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          collapsedIconColor: Colors.white,
          iconColor: Colors.white,
          backgroundColor: AppColors.surface,
          collapsedBackgroundColor: AppColors.surface,
          title: _buildCardHeader(Icons.person_outline, "Datos de Usuario", "Usuario actual: ${widget.usuarioInicial}"),
          children: [
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  _buildUserField("Nombre Completo", _nombreCtrl, Icons.badge_outlined),
                  const SizedBox(height: 20),
                  _buildUserField("Usuario", _usuarioCtrl, Icons.person_outline),
                  const SizedBox(height: 20),
                  _buildUserField("Nueva Contraseña", _passCtrl, Icons.lock_outline, isPass: true),
                  const SizedBox(height: 20),
                  _buildUserField("Confirmar Contraseña", _confirmPassCtrl, Icons.lock_outline, isPass: true, isConfirm: true),
                  const SizedBox(height: 20),
                  _buildActionButton("GUARDAR CAMBIOS PERFIL", _isSavingUser, _updateUser, AppColors.primary),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildCardHeader(IconData icon, String title, String sub) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: AppColors.primary, size: 22),
        ),
        const SizedBox(width: 15),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
            Text(sub, style: const TextStyle(color: Colors.white54, fontSize: 12)),
          ],
        ),
      ],
    );
  }

  Widget _buildUserField(String label, TextEditingController ctrl, IconData icon, {bool isPass = false, bool isConfirm = false}) {
    bool obscure = false;
    if (isPass) obscure = _obscurePass;
    if (isConfirm) obscure = _obscureConfirmPass;

    return TextField(
      controller: ctrl,
      obscureText: isPass || isConfirm ? obscure : false,
      style: const TextStyle(color: Colors.white, fontSize: 15),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white38, fontSize: 13),
        prefixIcon: Icon(icon, color: AppColors.primary.withOpacity(0.5), size: 20),
        suffixIcon: (isPass || isConfirm) ? IconButton(
          icon: Icon(obscure ? Icons.visibility_off : Icons.visibility, color: Colors.white24),
          onPressed: () => setState(() {
            if (isPass) {
              _obscurePass = !_obscurePass;
            } else {
              _obscureConfirmPass = !_obscureConfirmPass;
            }
          }),
        ) : null,
        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
        focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
      ),
    );
  }

  Widget _buildActionButton(String text, bool loading, VoidCallback onPressed, Color color) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          elevation: 0,
        ),
        child: loading 
          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2))
          : Text(text, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 1)),
      ),
    );
  }

  InputDecoration _inputDecoration(String prefix) {
    return InputDecoration(
      prefixIcon: Padding(
        padding: const EdgeInsets.only(top: 8.0),
        child: Text(prefix, style: const TextStyle(color: Colors.white24, fontSize: 18, fontWeight: FontWeight.bold)),
      ),
      prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
      focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
    );
  }
}
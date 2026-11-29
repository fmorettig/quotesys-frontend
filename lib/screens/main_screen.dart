import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'clientes_screen.dart';
import 'catalogo_screen.dart';
import 'dashboard_screen.dart';
import 'settings_screen.dart';
import 'presupuesto_screen.dart';
import '../services/config_service.dart';

class MainScreen extends StatefulWidget {
  // 1. Ahora recibimos AMBOS datos desde el Login
  final String nombreUsuario;
  final String usuarioActual;
  final int usuarioId;

  const MainScreen({
    super.key,
    required this.nombreUsuario,
    required this.usuarioId,
    required this.usuarioActual,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  late List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    ConfigService.cargarTasa();
    ConfigService.usuarioActualNombre = widget.nombreUsuario;

    _screens = [
      DashboardScreen(
        nombreUsuario: widget.nombreUsuario,
        onIrACotizar: () => setState(() => _selectedIndex = 3),
      ),
      const ClientesScreen(),
      const CatalogoScreen(),
      PresupuestoScreen(
        usuarioNombre: widget.nombreUsuario,
        onPresupuestoGuardado: () => setState(() => _selectedIndex = 0),
      ),
      SettingsScreen(
        usuarioId: widget.usuarioId,
        nombreInicial: widget.nombreUsuario,
        usuarioInicial: widget.usuarioActual,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    // Cálculo para el indicador (ajustado para 5 iconos: -1.0, -0.5, 0.0, 0.5, 1.0)
    double alignmentX = -1.0 + (_selectedIndex * 0.5);

    return Scaffold(
      backgroundColor: AppColors.bg,
      extendBody: true,
      body: Stack(
        children: [
          IndexedStack(index: _selectedIndex, children: _screens),

          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20, left: 15, right: 15),
              child: Container(
                height: 70,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(color: Colors.white.withOpacity(0.05)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    AnimatedAlign(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOutCubic,
                      alignment: Alignment(alignmentX, -1),
                      child: Container(
                        height: 4,
                        width: MediaQuery.of(context).size.width / 5 - 25,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(5),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(0.6),
                              blurRadius: 12,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                      ),
                    ),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildNavItem(0, Icons.grid_view_rounded, "Dash"),
                        _buildNavItem(1, Icons.group_outlined, "Clientes"),
                        _buildNavItem(
                          2,
                          Icons.inventory_2_outlined,
                          "Catálogo",
                        ),
                        _buildNavItem(3, Icons.description_outlined, "Cotizar"),
                        _buildNavItem(4, Icons.settings_outlined, "Ajustes"),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    bool isSelected = _selectedIndex == index;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedIndex = index),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 5),
            Icon(
              icon,
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
              size: isSelected ? 26 : 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'theme/app_colors.dart';
import 'screens/main_screen.dart';
import 'screens/login_screen.dart'; 
import 'screens/listado_presupuestos_screen.dart'; 
import 'screens/register_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializa el formato de fechas en español
  await initializeDateFormatting('es', null);

  runApp(const QuoteSysApp());
}

class QuoteSysApp extends StatelessWidget {
  const QuoteSysApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QuoteSys',
      debugShowCheckedModeBanner: false,
      
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: AppColors.bg,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.primary,
          surface: AppColors.surface,
          secondary: AppColors.primary,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            fontWeight: FontWeight.bold, 
            fontSize: 18, 
            color: Colors.white
          ),
        ),
      ),

      // 1. RUTA INICIAL
      initialRoute: '/login',
      
      // 2. MANEJO DINÁMICO DE RUTAS
      onGenerateRoute: (settings) {
        // Intentamos extraer los argumentos como un Map
        // Si por alguna razón son nulos o no son Map, usamos valores por defecto
        final args = settings.arguments as Map<String, dynamic>? ?? {
          'nombre': 'Usuario',
          'usuario': 'usuario',
          'id': 0,
        };

        // RUTA PRINCIPAL (MainScreen)
        if (settings.name == '/') {
          return MaterialPageRoute(
            builder: (context) => MainScreen(
              nombreUsuario: args['nombre'],
              usuarioActual: args['usuario'],
              usuarioId: args['id'],
            ),
          );
        }
        
        // RUTA LISTADO DE PRESUPUESTOS
        if (settings.name == '/listado_presupuestos') {
          return MaterialPageRoute(
            builder: (context) => ListadoPresupuestosScreen(
              usuarioNombre: args['nombre'],
            ),
          );
        }

        // RUTA LOGIN
        if (settings.name == '/login') {
          return MaterialPageRoute(
            builder: (context) => const LoginScreen(),
          );
        }

        // RUTA REGISTRO
        if (settings.name == '/register') {
          return MaterialPageRoute(
            builder: (context) => const RegisterScreen()
          );
        }

        return null; // Si no encuentra la ruta
      },
    );
  }
}
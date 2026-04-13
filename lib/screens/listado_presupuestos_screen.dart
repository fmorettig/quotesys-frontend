import 'package:flutter/material.dart';
import '../models/presupuesto_model.dart';
import '../services/presupuesto_service.dart';
import '../theme/app_colors.dart';
import 'detalle_presupuesto_screen.dart';

class ListadoPresupuestosScreen extends StatefulWidget {
  final String? usuarioNombre;

  const ListadoPresupuestosScreen({
    super.key,
    this.usuarioNombre,
  });

  @override
  State<ListadoPresupuestosScreen> createState() =>
      _ListadoPresupuestosScreenState();
}

class _ListadoPresupuestosScreenState extends State<ListadoPresupuestosScreen> {
  final PresupuestoService _service = PresupuestoService();

  // Variable para refrescar la lista
  UniqueKey _refreshKey = UniqueKey();

  void _refreshData() {
    setState(() {
      _refreshKey = UniqueKey();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text(
          "Todos los Presupuestos",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: FutureBuilder<List<Presupuesto>>(
        key: _refreshKey,
        future: _service.getAll(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF00E676)),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text(
                "Error al cargar presupuestos",
                style: TextStyle(color: Colors.redAccent),
              ),
            );
          }

          final lista = snapshot.data ?? [];

          // Ordenar por ID descendente (más nuevos primero)
          final listaOrdenada = List<Presupuesto>.from(lista)
            ..sort((a, b) => (b.id ?? 0).compareTo(a.id ?? 0));

          if (listaOrdenada.isEmpty) {
            return _buildEmptyState();
          }

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            itemCount: listaOrdenada.length,
            itemBuilder: (context, index) =>
                _buildPresupuestoCard(listaOrdenada[index]),
          );
        },
      ),
    );
  }

  Widget _buildPresupuestoCard(Presupuesto p) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DetallePresupuestoScreen(
          presupuesto: p,
          usuarioNombre: widget.usuarioNombre,
        ),
          ),
        ).then((_) => _refreshData()),
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.white.withOpacity(0.05)),
          ),
          child: Row(
            children: [
              // Columna 1: ID, Concepto y Sub-concepto
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.numeroControl ?? "ID: ${p.id}",
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      p.concepto,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    // Muestra el subConcepto solo si no está vacío
                    if (p.subConcepto != null && p.subConcepto!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          p.subConcepto!,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.4),
                            fontSize: 10,
                            fontStyle: FontStyle.italic,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ),

              // Columna 2: Cliente
              Expanded(
                flex: 2,
                child: Text(
                  p.clienteNombre ?? "Sin cliente",
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              // Columna 3: Estado y Acción
              Expanded(
                flex: 2,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _buildStatusBadge(p.estado),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right,
                      color: Colors.white24,
                      size: 16,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String estado) {
    String est = estado.toLowerCase();
    Color color = const Color(0xFF03A9F4); // Azul (Enviado)
    if (est == 'aprobado') color = const Color(0xFF00E676); // Verde
    if (est == 'rechazado') color = Colors.redAccent; // Rojo

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        estado.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 8,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.insert_drive_file_outlined,
            color: Colors.white.withOpacity(0.05),
            size: 60,
          ),
          const SizedBox(height: 15),
          const Text(
            "No hay presupuestos registrados",
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
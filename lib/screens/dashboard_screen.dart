import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_colors.dart';
import '../models/presupuesto_model.dart';
import '../services/presupuesto_service.dart';
import '../services/config_service.dart';
import 'detalle_presupuesto_screen.dart';

class DashboardScreen extends StatefulWidget {
  final String nombreUsuario;
  final VoidCallback? onIrACotizar;

  const DashboardScreen({
    super.key,
    required this.nombreUsuario,
    this.onIrACotizar,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final PresupuestoService _service = PresupuestoService();
  late String nombreUsuario;

  bool cargandoTasa = true;
  Future<List<Presupuesto>>? _futurePresupuestos;

  @override
  void initState() {
    super.initState();
    nombreUsuario = widget.nombreUsuario;
    _cargarDatosIniciales();
    ConfigService.presupuestosVersion.addListener(_onPresupuestosChanged);
  }

  void _onPresupuestosChanged() {
    if (mounted) _refreshData();
  }

  @override
  void dispose() {
    ConfigService.presupuestosVersion.removeListener(_onPresupuestosChanged);
    super.dispose();
  }

  void _cargarDatosIniciales() {
    _cargarTasa();
    setState(() {
      _futurePresupuestos = _service.getAll();
    });
  }

  Future<void> _cargarTasa() async {
    await ConfigService.cargarTasa();
    if (mounted) {
      setState(() => cargandoTasa = false);
    }
  }

  Future<void> _refreshData() async {
    await _cargarTasa();
    setState(() {
      _futurePresupuestos = _service.getAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    String fechaActual = DateFormat(
      "EEEE, dd 'de' MMMM yyyy",
      'es',
    ).format(DateTime.now());
    fechaActual = fechaActual[0].toUpperCase() + fechaActual.substring(1);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "DASHBOARD",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Colors.white,
              ),
            ),
            Text(
              "Resumen de Gestión",
              style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
            ),
          ],
        ),
        actions: [_buildTasaChip(), const SizedBox(width: 8)],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        color: const Color(0xFF00E676),
        child: FutureBuilder<List<Presupuesto>>(
          future: _futurePresupuestos,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !cargandoTasa) {
              return const Center(
                child: CircularProgressIndicator(color: Color(0xFF00E676)),
              );
            }

            if (snapshot.hasError) {
              return Center(
                child: Text(
                  "Error de conexión con el servidor",
                  style: TextStyle(color: Colors.redAccent.withOpacity(0.8)),
                ),
              );
            }

            final lista = snapshot.data ?? [];
            final listaReciente = List<Presupuesto>.from(lista)
              ..sort((a, b) => (b.id ?? 0).compareTo(a.id ?? 0));

            double montoTotal = lista.fold(0, (sum, p) => sum + p.totalUsd);
            int aprobados =
                lista.where((p) => p.estado.toLowerCase() == 'aprobado').length;

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "¡Hola, $nombreUsuario!",
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    fechaActual,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 25),
                  _buildActionButton(context),
                  const SizedBox(height: 35),
                  const Text(
                    "INDICADORES",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                      letterSpacing: 1.2,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      _buildStatCard(
                        "${lista.length}",
                        "Presupuestos",
                        Icons.description_outlined,
                      ),
                      const SizedBox(width: 10),
                      _buildStatCard(
                        "\$${NumberFormat("#,###").format(montoTotal)}",
                        "Total Cotizado",
                        Icons.attach_money,
                      ),
                      const SizedBox(width: 10),
                      _buildStatCard(
                        "$aprobados",
                        "Aprobados",
                        Icons.check_circle_outline,
                      ),
                    ],
                  ),
                  const SizedBox(height: 35),
                  _buildSeccionRecientes(listaReciente),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildActionButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton.icon(
        onPressed: () {
          if (widget.onIrACotizar != null) {
            widget.onIrACotizar!();
          } else {
            Navigator.pushNamed(
              context,
              '/crear_presupuesto',
            ).then((_) => _refreshData());
          }
        },
        icon: const Icon(Icons.add, color: Colors.black),
        label: const Text(
          "NUEVO PRESUPUESTO",
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF00E676),
          foregroundColor: Colors.black,
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
      ),
    );
  }

  Widget _buildTasaChip() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF00E676).withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF00E676).withOpacity(0.3)),
      ),
      child: Center(
        child: ValueListenableBuilder<bool>(
          valueListenable: ConfigService.cargandoTasa,
          builder: (context, cargando, _) {
            if (cargando) {
              return const SizedBox(
                width: 10,
                height: 10,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFF00E676),
                ),
              );
            }
            return ValueListenableBuilder<double>(
              valueListenable: ConfigService.tasaNotifier,
              builder: (context, tasa, _) {
                return Text(
                  "BCV: ${tasa.toStringAsFixed(2)}",
                  style: const TextStyle(
                    color: Color(0xFF00E676),
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildStatCard(String value, String label, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Column(
          children: [
            Icon(icon, color: const Color(0xFF00E676), size: 22),
            const SizedBox(height: 10),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 9,
                color: AppColors.textSecondary,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeccionRecientes(List<Presupuesto> presupuestos) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "PRESUPUESTOS RECIENTES",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
            TextButton(
              onPressed:
                  () => Navigator.pushNamed(
                    context,
                    '/listado_presupuestos',
                    arguments: {'nombre': widget.nombreUsuario},
                  ).then((_) => _refreshData()),
              child: const Text(
                "Ver todos",
                style: TextStyle(color: Color(0xFF00E676), fontSize: 11),
              ),
            ),
          ],
        ),
        if (presupuestos.isEmpty)
          _buildEmptyState()
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: presupuestos.length > 5 ? 5 : presupuestos.length,
            itemBuilder:
                (context, index) => _buildPresupuestoCard(presupuestos[index]),
          ),
      ],
    );
  }

  Widget _buildPresupuestoCard(Presupuesto p) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap:
            () => Navigator.push(
              context,
              MaterialPageRoute(
                builder:
                    (context) => DetallePresupuestoScreen(
                      presupuesto: p,
                      usuarioNombre: widget.nombreUsuario,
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
                    const SizedBox(height: 2),
                    Text(
                      p.concepto,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 11,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  p.clienteNombre ?? "Sin cliente",
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Expanded(
                flex: 2,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    _buildStatusBadge(p.estado),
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
    Color color = const Color(0xFF03A9F4);
    if (est == 'aprobado') color = const Color(0xFF00E676);
    if (est == 'rechazado') color = Colors.redAccent;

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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withOpacity(0.02)),
      ),
      child: Column(
        children: [
          Icon(
            Icons.insert_drive_file_outlined,
            color: Colors.white.withOpacity(0.05),
            size: 40,
          ),
          const SizedBox(height: 12),
          const Text(
            "No hay registros",
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
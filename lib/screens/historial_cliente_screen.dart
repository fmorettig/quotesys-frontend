import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_colors.dart';
import '../models/cliente_model.dart';
import '../models/presupuesto_model.dart';
import '../services/presupuesto_service.dart';
import '../services/factura_service.dart';
import '../services/ticket_pdf_service.dart';
import '../services/config_service.dart';
import 'detalle_presupuesto_screen.dart';

class HistorialClienteScreen extends StatefulWidget {
  final Cliente cliente;

  const HistorialClienteScreen({super.key, required this.cliente});

  @override
  State<HistorialClienteScreen> createState() => _HistorialClienteScreenState();
}

class _HistorialClienteScreenState extends State<HistorialClienteScreen> {
  late Future<List<Presupuesto>> _historialFuture;
  final FacturaService _facturaService = FacturaService();

  @override
  void initState() {
    super.initState();
    _refreshHistorial();
  }

  void _refreshHistorial() {
    setState(() {
      _historialFuture = PresupuestoService().getByCliente(widget.cliente.id);
    });
  }

  Future<void> _reimprimirTicket(Presupuesto p) async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Buscando datos de facturación...")),
    );

    try {
      final factura = await _facturaService.getFacturaByPresupuestoId(p.id!);

      if (factura != null && mounted) {
        await TicketPdfService.generarFacturaPDF(
          factura: factura,
          cliente: widget.cliente,
          partidas: p.items,
          usuarioNombre: ConfigService.usuarioActualNombre,
        );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("No se encontró factura para este presupuesto."),
              backgroundColor: Colors.orangeAccent,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Error al recuperar la factura"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.cliente.nombre.toUpperCase(),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            letterSpacing: 1.2,
            color: Colors.white,
          ),
        ),
      ),
      body: Column(
        children: [
          _buildHeaderInfo(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "HISTORIAL DE SERVICIOS",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                  ),
                ),
                Text(
                  "${widget.cliente.totalServicios} Total",
                  style: const TextStyle(
                    color: Color(0xFF00E676),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Presupuesto>>(
              future: _historialFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: Color(0xFF00E676)),
                  );
                } else if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      "Error al cargar historial",
                      style: TextStyle(color: Colors.redAccent),
                    ),
                  );
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return _buildEmptyState();
                }

                final presupuestos = snapshot.data!;
                return RefreshIndicator(
                  onRefresh: () async => _refreshHistorial(),
                  color: const Color(0xFF00E676),
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    itemCount: presupuestos.length,
                    itemBuilder:
                        (context, index) =>
                            _buildPresupuestoItem(presupuestos[index]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderInfo() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 35,
            backgroundColor: const Color(0xFF00E676).withOpacity(0.2),
            child: Text(
              widget.cliente.nombre.isNotEmpty
                  ? widget.cliente.nombre[0].toUpperCase()
                  : "?",
              style: const TextStyle(
                color: Color(0xFF00E676),
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _infoRow(
                  Icons.phone_android,
                  widget.cliente.telefono ?? "No asignado",
                ),
                const SizedBox(height: 8),
                _infoRow(
                  Icons.email_outlined,
                  widget.cliente.email ?? "No asignado",
                ),
                const SizedBox(height: 8),
                _infoRow(
                  Icons.location_on_outlined,
                  widget.cliente.direccion ?? "Sin dirección",
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.white54),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildPresupuestoItem(Presupuesto p) {
    Color statusColor;
    bool esAprobado =
        p.estado.toLowerCase() == 'aprobado' ||
        p.estado.toLowerCase() == 'facturado';

    switch (p.estado.toLowerCase()) {
      case 'aprobado':
      case 'facturado':
        statusColor = const Color(0xFF00E676);
        break;
      case 'rechazado':
        statusColor = Colors.redAccent;
        break;
      case 'enviado':
        statusColor = Colors.blueAccent;
        break;
      default:
        statusColor = const Color(0xFFFFB74D);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (context) => DetallePresupuestoScreen(
                    presupuesto: p,
                    esLectura: true,
                    usuarioNombre: ConfigService.usuarioActualNombre,
                  ),
            ),
          ).then((_) => _refreshHistorial());
        },
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.white.withOpacity(0.03)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.description_outlined,
                  color: statusColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.concepto,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      "${p.numeroControl} • ${DateFormat('dd/MM/yyyy').format(p.fechaCreacion ?? DateTime.now())}",
                      style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        "\$${p.totalUsd.toStringAsFixed(2)}",
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        p.estado.toUpperCase(),
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                  if (esAprobado) ...[
                    const SizedBox(width: 10),
                    Container(width: 1, height: 25, color: Colors.white10),
                    IconButton(
                      icon: const Icon(
                        Icons.print_rounded,
                        color: Color(0xFF00E676),
                        size: 20,
                      ),
                      onPressed: () => _reimprimirTicket(p),
                      tooltip: "Imprimir Ticket",
                    ),
                  ],
                ],
              ),
            ],
          ),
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
            Icons.history_toggle_off_rounded,
            size: 60,
            color: Colors.white.withOpacity(0.1),
          ),
          const SizedBox(height: 15),
          const Text(
            "Este cliente no tiene presupuestos",
            style: TextStyle(color: Colors.white38),
          ),
        ],
      ),
    );
  }
}
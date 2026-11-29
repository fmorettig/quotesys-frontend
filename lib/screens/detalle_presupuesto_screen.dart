import 'package:flutter/material.dart';
import '../models/presupuesto_model.dart';
import '../models/cliente_model.dart'; 
import '../models/factura_model.dart';
import '../services/presupuesto_service.dart';
import '../theme/app_colors.dart';
import '../services/factura_service.dart'; 
import '../services/ticket_pdf_service.dart';
import '../services/pdf_service.dart'; // IMPORTANTE: El servicio del presupuesto profesional
import '../services/config_service.dart';

class DetallePresupuestoScreen extends StatefulWidget {
  final Presupuesto presupuesto;
  final bool esLectura;
  final String? usuarioNombre;

  const DetallePresupuestoScreen({
    super.key,
    required this.presupuesto,
    this.esLectura = false,
    this.usuarioNombre,
  });

  @override
  State<DetallePresupuestoScreen> createState() =>
      _DetallePresupuestoScreenState();
}

class _DetallePresupuestoScreenState extends State<DetallePresupuestoScreen> {
  final PresupuestoService _service = PresupuestoService();
  final FacturaService _facturaService = FacturaService(); 
  bool _isUpdating = false;
  bool _isGeneratingPdf = false;
String get _nombreAutor =>
    (widget.usuarioNombre != null && widget.usuarioNombre!.isNotEmpty)
        ? widget.usuarioNombre!
        : ConfigService.usuarioActualNombre;
  late String _estadoActual;

  @override
  void initState() {
    super.initState();
    _estadoActual = widget.presupuesto.estado;
  }


Future<void> _verPresupuestoPdf() async {
  if (_isGeneratingPdf) return;
  setState(() => _isGeneratingPdf = true);

  try {
    final clienteData = Cliente(
      id: widget.presupuesto.clienteId,
      nombre: widget.presupuesto.clienteNombre ?? "Cliente General",
      email: widget.presupuesto.clienteEmail,
      telefono: widget.presupuesto.clienteTelefono,
      direccion: widget.presupuesto.clienteDireccion,
    );

    final ok = await PdfService.generarPresupuestoPDF(
      cliente: clienteData,
      concepto: widget.presupuesto.concepto,
      subConcepto: widget.presupuesto.subConcepto ?? "",
      partidas: widget.presupuesto.items,
      tasa: widget.presupuesto.tasaBcv,
      numeroPresupuesto: widget.presupuesto.numeroControl ?? "S/N",
      usuarioNombre: _nombreAutor,
    );

    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("No se pudo generar el PDF del presupuesto"),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  } finally {
    if (mounted) setState(() => _isGeneratingPdf = false);
  }
}

Future<void> _reimprimirDesdeDetalle() async {
  if (_isGeneratingPdf) return;
  setState(() => _isGeneratingPdf = true);

  try {
    final factura = await _facturaService.getFacturaByPresupuestoId(
      widget.presupuesto.id!,
    );

    if (factura != null && mounted) {
      final clienteData = Cliente(
        id: factura.clienteId,
        nombre: widget.presupuesto.clienteNombre ?? "Cliente General",
        email: "",
        telefono: "",
      );

      await TicketPdfService.generarFacturaPDF(
        cliente: clienteData,
        factura: factura,
        partidas: widget.presupuesto.items,
        usuarioNombre: _nombreAutor,
      );
    } else {
      throw Exception("No se encontró la factura");
    }
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Error: No se pudo recuperar la factura del servidor"),
          backgroundColor: Colors.orange,
        ),
      );
    }
  } finally {
    if (mounted) setState(() => _isGeneratingPdf = false);
  }
}

Future<void> _cambiarEstado(String nuevoEstado) async {
  setState(() => _isUpdating = true);

  try {
    bool exito = await _service.actualizarEstado(
      widget.presupuesto.id!,
      nuevoEstado,
    );

    if (exito) {
      ConfigService.notificarCambioPresupuestos();
      if (mounted) setState(() => _estadoActual = nuevoEstado);

      if (nuevoEstado == "Aprobado") {
        final factura = await _facturaService.generarFactura(
          widget.presupuesto.id!,
        );

        if (factura != null && mounted) {
          final clienteData = Cliente(
            id: factura.clienteId,
            nombre: widget.presupuesto.clienteNombre ?? "Cliente General",
            email: "",
            telefono: "",
          );

          await TicketPdfService.generarFacturaPDF(
            cliente: clienteData,
            factura: factura,
            partidas: widget.presupuesto.items,
            usuarioNombre: _nombreAutor,
          );
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Presupuesto $nuevoEstado correctamente"),
            backgroundColor: const Color(0xFF00E676),
          ),
        );
      }
    } else {
      throw Exception("Error en la respuesta del servidor");
    }
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Error al procesar la solicitud"),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  } finally {
    if (mounted) setState(() => _isUpdating = false);
  }
}




  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF00E676);
    bool esAprobado = _estadoActual.toLowerCase() == 'aprobado' || _estadoActual.toLowerCase() == 'facturado';

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.presupuesto.numeroControl ?? "Detalle",
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
                  _buildStatusBadge(_estadoActual),
                  const SizedBox(height: 25),

                  // BOTÓN DE VISTA PREVIA PROFESIONAL (Siempre disponible)
                  _buildSecondaryActionBtn(
                    label: "VER PRESUPUESTO ",
                    icon: Icons.picture_as_pdf_rounded,
                    onTap: _verPresupuestoPdf,
                    color: Colors.blueAccent,
                  ),
                  
                  const SizedBox(height: 25),
                  const Text("CLIENTE", 
                    style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  _buildInfoCard(
                    child: Row(
                      children: [
                        const Icon(Icons.person, color: primaryColor, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(widget.presupuesto.clienteNombre ?? "Sin nombre", 
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                              if (widget.presupuesto.clienteEmail != null && widget.presupuesto.clienteEmail!.isNotEmpty)
                                Text(widget.presupuesto.clienteEmail!, 
                                  style: const TextStyle(color: Colors.white54, fontSize: 12)),
                              if (widget.presupuesto.clienteTelefono != null && widget.presupuesto.clienteTelefono!.isNotEmpty)
                                Text(widget.presupuesto.clienteTelefono!, 
                                  style: const TextStyle(color: Colors.white54, fontSize: 12)),
                              if (widget.presupuesto.clienteDireccion != null && widget.presupuesto.clienteDireccion!.isNotEmpty)
                                Text(widget.presupuesto.clienteDireccion!, 
                                  style: const TextStyle(color: Colors.white54, fontSize: 12)),
                              const SizedBox(height: 6),
                              Text(widget.presupuesto.concepto, 
                                style: const TextStyle(color: Colors.white54, fontSize: 12)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),
                  const Text("PARTIDAS", 
                    style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  _buildPartidasList(),

                  const SizedBox(height: 25),
                  const Text("RESUMEN ECONÓMICO", 
                    style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  _buildInfoCard(
                    child: Column(
                      children: [
                        _rowTotal("Total USD", "\$${widget.presupuesto.totalUsd.toStringAsFixed(2)}", Colors.white, isLarge: true),
                        const Divider(color: Colors.white10, height: 20),
                        _rowTotal("Tasa BCV", "${widget.presupuesto.tasaBcv.toStringAsFixed(2)} Bs.", Colors.white38, isLarge: false),
                        const SizedBox(height: 8),
                        _rowTotal("Total Bs.", "Bs. ${widget.presupuesto.totalBs.toStringAsFixed(2)}", primaryColor, isLarge: true),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Botones de acción (Aprobar/Rechazar) si no está finalizado
                  if (!widget.esLectura && _estadoActual.toLowerCase() != 'aprobado' && _estadoActual.toLowerCase() != 'rechazado' && _estadoActual.toLowerCase() != 'facturado') ...[
                    if (_isUpdating)
                      const Center(child: CircularProgressIndicator(color: primaryColor))
                    else
                      _buildActionButtons(),
                  ],
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
          
          // Barra inferior solo si ya está aprobado/facturado para ver el ticket
          if (esAprobado) _buildBottomAction(),
        ],
      ),
    );
  }

  // --- WIDGETS AUXILIARES ---

  Widget _buildSecondaryActionBtn({
    required String label, 
    required IconData icon, 
    required VoidCallback onTap,
    required Color color
  }) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          side: BorderSide(color: color.withOpacity(0.5)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _buildBottomAction() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: Colors.white.withOpacity(0.05))),
      ),
      child: SafeArea(
        child: ElevatedButton.icon(
          onPressed: _reimprimirDesdeDetalle,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF00E676),
            foregroundColor: Colors.black,
            minimumSize: const Size(double.infinity, 54),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            elevation: 0,
          ),
          icon: const Icon(Icons.receipt_long_rounded, size: 20),
          label: const Text("VISUALIZAR TICKET OFICIAL", 
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 0.5)),
        ),
      ),
    );
  }

  Widget _buildPartidasList() {
    final items = widget.presupuesto.items;
    return Column(
      children: items.map((item) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.nombre, 
                    style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                  if (item.descripcion != null && item.descripcion!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        item.descripcion!,
                        style: const TextStyle(color: Colors.white38, fontSize: 11, fontStyle: FontStyle.italic),
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text("${item.cantidad} x \$${item.precioUnitario.toStringAsFixed(2)}", 
                    style: const TextStyle(color: Colors.white38, fontSize: 11)),
                ],
              ),
            ),
            Text("\$${item.subtotal.toStringAsFixed(2)}", 
              style: const TextStyle(color: Color(0xFF00E676), fontWeight: FontWeight.bold, fontSize: 15)),
          ],
        ),
      )).toList(),
    );
  }

  Widget _buildStatusBadge(String estado) {
    Color color = const Color(0xFFFFB74D);
    if (estado.toLowerCase() == "aprobado" || estado.toLowerCase() == "facturado") color = const Color(0xFF00E676);
    if (estado.toLowerCase() == "rechazado") color = Colors.redAccent;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text("ESTADO ACTUAL", 
            style: TextStyle(color: color.withOpacity(0.6), fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
          const SizedBox(height: 4),
          Text(estado.toUpperCase(), 
            style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }

  Widget _buildInfoCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface, 
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.03)),
      ),
      child: child,
    );
  }

  Widget _rowTotal(String label, String value, Color color, {required bool isLarge}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)),
        Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: isLarge ? 18 : 13)),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(child: _actionBtn("RECHAZAR", Colors.redAccent, () => _cambiarEstado("Rechazado"))),
        const SizedBox(width: 15),
        Expanded(child: _actionBtn("APROBAR", const Color(0xFF00E676), () => _cambiarEstado("Aprobado"))),
      ],
    );
  }

  Widget _actionBtn(String label, Color color, VoidCallback onTap) {
    return SizedBox(
      height: 54,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color.withOpacity(0.08),
          foregroundColor: color,
          elevation: 0,
          side: BorderSide(color: color.withOpacity(0.4), width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
      ),
    );
  }
}
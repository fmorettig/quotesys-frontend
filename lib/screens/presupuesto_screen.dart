import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_colors.dart';
import '../models/cliente_model.dart';
import '../models/presupuesto_model.dart';
import '../services/cliente_service.dart';
import '../services/catalogo_service.dart';
import '../services/pdf_service.dart';
import '../services/presupuesto_service.dart';
import '../services/config_service.dart';

class PresupuestoScreen extends StatefulWidget {
  final String usuarioNombre;
  final VoidCallback? onPresupuestoGuardado;

  const PresupuestoScreen({
    super.key,
    required this.usuarioNombre,
    this.onPresupuestoGuardado,
  });

  @override
  State<PresupuestoScreen> createState() => _PresupuestoScreenState();
}

class _PresupuestoScreenState extends State<PresupuestoScreen> {
  final PresupuestoService _presupuestoService = PresupuestoService();
  Cliente? _clienteSeleccionado;
  final List<ItemCotizacion> _partidas = [];
  final TextEditingController _conceptoCtrl = TextEditingController();
  final TextEditingController _subConceptoCtrl = TextEditingController();

  bool _isLoadingTasa = true;
  bool _isSaving = false;
  double get _tasaActual => ConfigService.tasaActual;

  @override
  void initState() {
    super.initState();
    _fetchTasa();
  }

  @override
  void dispose() {
    _conceptoCtrl.dispose();
    _subConceptoCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchTasa() async {
    if (!mounted) return;
    setState(() => _isLoadingTasa = true);
    await ConfigService.cargarTasa();
    if (!mounted) return;
    setState(() => _isLoadingTasa = false);
  }

  Future<void> _guardarYPrevisualizar() async {
    if (_clienteSeleccionado == null || _partidas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Selecciona un cliente y al menos una partida"),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final now = DateTime.now();
    final String numPresupuesto =
        "Q-${DateFormat('yyyyMMdd').format(now)}-${now.millisecond}";

    final List<ItemCotizacion> partidasPdf = List.from(_partidas);

    final nuevoPresupuesto = Presupuesto(
      clienteId: _clienteSeleccionado!.id,
      clienteNombre: _clienteSeleccionado!.nombre,
      concepto:
          _conceptoCtrl.text.isEmpty
              ? "Servicio Técnico IT"
              : _conceptoCtrl.text,
      subConcepto: _subConceptoCtrl.text,
      tasaBcv: _tasaActual,
      items: partidasPdf,
      estado: "Enviado",
    );

    try {
      bool guardado = await _presupuestoService.crear(nuevoPresupuesto);

      if (guardado) {
        await PdfService.generarPresupuestoPDF(
          cliente: _clienteSeleccionado!,
          concepto: nuevoPresupuesto.concepto,
          subConcepto: nuevoPresupuesto.subConcepto ?? "",
          partidas: partidasPdf,
          tasa: _tasaActual,
          numeroPresupuesto: numPresupuesto,
          usuarioNombre: widget.usuarioNombre,
        );

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("¡Presupuesto generado y guardado!"),
            backgroundColor: Color(0xFF00E676),
          ),
        );

        ConfigService.notificarCambioPresupuestos();
        setState(() {
          _clienteSeleccionado = null;
          _partidas.clear();
          _conceptoCtrl.clear();
          _subConceptoCtrl.clear();
          _isSaving = false;
        });
        widget.onPresupuestoGuardado?.call();
      } else {
        throw Exception("No se pudo guardar en la base de datos");
      }
    } catch (e) {
      debugPrint("ERROR EN GENERACIÓN: $e");
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e"), backgroundColor: Colors.redAccent),
      );
    }
  }

  double get _totalUsd => _partidas.fold(0, (sum, item) => sum + item.subtotal);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "GENERADOR",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Colors.white,
              ),
            ),
            Text(
              "Crear Presupuesto",
              style: TextStyle(fontSize: 11, color: Colors.white54),
            ),
          ],
        ),
      ),
      body:
          _isLoadingTasa
              ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF00E676)),
              )
              : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    _buildSectionHeader(
                      "CLIENTE",
                      action: "Cambiar",
                      onAction: _seleccionarCliente,
                    ),
                    _buildCard(
                      child:
                          _clienteSeleccionado == null
                              ? const Text(
                                "Seleccionar un cliente...",
                                style: TextStyle(color: Colors.white24),
                              )
                              : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _clienteSeleccionado?.nombre ?? "",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    "${_clienteSeleccionado?.email ?? ''}  •  ${_clienteSeleccionado?.telefono ?? ''}",
                                    style: const TextStyle(
                                      color: Colors.white54,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      "CONCEPTO / DESCRIPCIÓN",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildCard(
                      child: Column(
                        children: [
                          TextField(
                            controller: _conceptoCtrl,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                            ),
                            decoration: const InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              hintText: "Título del servicio...",
                              hintStyle: TextStyle(color: Colors.white24),
                            ),
                          ),
                          TextField(
                            controller: _subConceptoCtrl,
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 11,
                            ),
                            decoration: const InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              hintText: "Detalles adicionales",
                              hintStyle: TextStyle(color: Colors.white24),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 25),
                    const Text(
                      "PARTIDAS",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    _buildHeaderTabla(),
                    const Divider(color: Colors.white10, height: 1),
                    ..._partidas.map((item) => _buildFilaItem(item)),
                    const SizedBox(height: 15),
                    _btnAgregarPartida(),
                    const SizedBox(height: 30),
                    _buildCuadroTotales(),
                    const SizedBox(height: 20),
                    _btnGuardarPrincipal(),
                    const SizedBox(height: 110),
                  ],
                ),
              ),
    );
  }

  Widget _btnGuardarPrincipal() {
    bool canSave =
        _partidas.isNotEmpty && _clienteSeleccionado != null && !_isSaving;
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: canSave ? _guardarYPrevisualizar : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF00E676),
          foregroundColor: Colors.black,
          disabledBackgroundColor: Colors.white10,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child:
            _isSaving
                ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    color: Colors.black,
                    strokeWidth: 2,
                  ),
                )
                : const Text(
                  "GUARDAR Y PREVISUALIZAR PDF",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
      ),
    );
  }

  Widget _buildSectionHeader(
    String title, {
    required String action,
    required VoidCallback onAction,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
        TextButton(
          onPressed: onAction,
          child: Text(
            action,
            style: const TextStyle(color: Color(0xFF00E676), fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: child,
    );
  }

  Widget _buildHeaderTabla() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              "Concepto",
              style: TextStyle(color: Colors.white38, fontSize: 10),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "Cant.",
              style: TextStyle(color: Colors.white38, fontSize: 10),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "Precio U.",
              style: TextStyle(color: Colors.white38, fontSize: 10),
              textAlign: TextAlign.right,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "Total",
              style: TextStyle(color: Colors.white38, fontSize: 10),
              textAlign: TextAlign.right,
            ),
          ),
          SizedBox(width: 30),
        ],
      ),
    );
  }

  Widget _buildFilaItem(ItemCotizacion item) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.white10)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.nombre,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (item.descripcion != null && item.descripcion!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      item.descripcion!,
                      style: const TextStyle(
                        color: Colors.white38,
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
          Expanded(
            flex: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap:
                      () => setState(
                        () => item.cantidad > 1 ? item.cantidad-- : null,
                      ),
                  child: const Icon(
                    Icons.remove_circle_outline,
                    color: Colors.white24,
                    size: 16,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    "${item.cantidad}",
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() => item.cantidad++),
                  child: const Icon(
                    Icons.add_circle_outline,
                    color: Colors.white24,
                    size: 16,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "\$${item.precioUnitario.toStringAsFixed(0)}",
              style: const TextStyle(color: Colors.white, fontSize: 12),
              textAlign: TextAlign.right,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "\$${item.subtotal.toStringAsFixed(0)}",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.right,
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.delete_outline,
              color: Colors.white38,
              size: 18,
            ),
            onPressed: () => setState(() => _partidas.remove(item)),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  Widget _btnAgregarPartida() {
    return ElevatedButton.icon(
      onPressed: _abrirCatalogo,
      icon: const Icon(Icons.add, size: 16),
      label: const Text(
        "AGREGAR ",
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF00E676),
        foregroundColor: Colors.black,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  Widget _buildCuadroTotales() {
    return ValueListenableBuilder<double>(
      valueListenable: ConfigService.tasaNotifier,
      builder: (context, tasaActual, _) {
        final totalUsd = _totalUsd;
        final totalBs = totalUsd * tasaActual;

        return Align(
          alignment: Alignment.centerRight,
          child: Container(
            width: 240,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Tasa Ref.",
                      style: TextStyle(color: Colors.white38, fontSize: 11),
                    ),
                    Text(
                      "Bs. ${tasaActual.toStringAsFixed(2)}",
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const Divider(color: Colors.white10, height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "TOTAL USD",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      "\$${totalUsd.toStringAsFixed(2)}",
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "TOTAL BS",
                      style: TextStyle(
                        color: Color(0xFF00E676),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      "Bs. ${totalBs.toStringAsFixed(2)}",
                      style: const TextStyle(
                        color: Color(0xFF00E676),
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _seleccionarCliente() async {
    final clientes = await ClienteService().getAll();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (context) => ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: clientes.length,
            itemBuilder:
                (context, i) => ListTile(
                  title: Text(
                    clientes[i].nombre,
                    style: const TextStyle(color: Colors.white),
                  ),
                  subtitle: Text(
                    clientes[i].email ?? "Sin correo",
                    style: const TextStyle(color: Colors.white38, fontSize: 11),
                  ),
                  onTap: () {
                    setState(() => _clienteSeleccionado = clientes[i]);
                    Navigator.pop(context);
                  },
                ),
          ),
    );
  }

  void _abrirCatalogo() async {
    final items = await CatalogoService().getAll();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (context) => FractionallySizedBox(
            heightFactor: 0.8,
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    "SELECCIONAR ITEM",
                    style: TextStyle(
                      color: Color(0xFF00E676),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: items.length,
                    itemBuilder:
                        (context, i) => ListTile(
                          leading: Icon(
                            items[i].tipo == 'SERVICIO'
                                ? Icons.handyman
                                : Icons.inventory_2,
                            color: const Color(0xFF00E676),
                            size: 20,
                          ),
                          title: Text(
                            items[i].nombre,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            items[i].descripcion ?? "Sin descripción",
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 11,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Text(
                            "\$${items[i].precio}",
                            style: const TextStyle(
                              color: Color(0xFF00E676),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onTap: () {
                            setState(
                              () => _partidas.add(
                                ItemCotizacion(
                                  catalogoId: items[i].id,
                                  nombre: items[i].nombre,
                                  descripcion: items[i].descripcion,
                                  precioUnitario: items[i].precio.toDouble(),
                                  cantidad: 1,
                                ),
                              ),
                            );
                            Navigator.pop(context);
                          },
                        ),
                  ),
                ),
              ],
            ),
          ),
    );
  }
}
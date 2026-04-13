import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../theme/app_colors.dart';
import '../services/catalogo_service.dart';
import '../models/catalogo_model.dart';

class CatalogoScreen extends StatefulWidget {
  const CatalogoScreen({super.key});

  @override
  State<CatalogoScreen> createState() => _CatalogoScreenState();
}

class _CatalogoScreenState extends State<CatalogoScreen> {
  final CatalogoService _service = CatalogoService();

  List<CatalogoItem> _allItems = [];
  List<CatalogoItem> _filteredItems = [];

  bool _isLoading = true;
  String _filtroActual = 'TODOS';
  double _tasaActual = 1.0;

  final TextEditingController _nombreCtrl = TextEditingController();
  final TextEditingController _precioCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();
  String _tipoSeleccionado = 'SERVICIO';

  final Map<String, String> _nombresVista = {
    'TODOS': 'Todos',
    'SERVICIO': 'Mano de Obra',
    'PRODUCTO': 'Hardware',
  };

  static const Color successVerde = Color(0xFF00E676);

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _precioCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    final data = await _service.getAll();

    double tasaCargada = 1.0;
    try {
      final resTasa = await http
          .get(Uri.parse("https://quotesys-backend.onrender.com/config/tasa"))
          .timeout(const Duration(seconds: 3));
      if (resTasa.statusCode == 200) {
        final Map<String, dynamic> body = jsonDecode(resTasa.body);
        tasaCargada = (body['tasa_dolar'] as num).toDouble();
      }
    } catch (e) {
      debugPrint("Error obteniendo tasa: $e");
    }

    if (!mounted) return;

    setState(() {
      _allItems = data;
      _tasaActual = tasaCargada;
      _aplicarFiltros();
      _isLoading = false;
    });
  }

  void _aplicarFiltros() {
    setState(() {
      _filteredItems = _allItems.where((item) {
        return _filtroActual == 'TODOS' || item.tipo == _filtroActual;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: false,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "CATÁLOGO",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Colors.white,
              ),
            ),
            Text(
              "Mano de Obra y Hardware",
              style: TextStyle(fontSize: 11, color: Colors.white54),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _fetchData,
            icon: const Icon(Icons.refresh, color: Color(0xFF00E676)),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.05),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.sync_alt_rounded,
                  size: 14,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  "Tasa BCV: ${_tasaActual.toStringAsFixed(2)} Bs.",
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          _buildFiltros(),
          Padding(
            padding: const EdgeInsets.fromLTRB(25, 20, 20, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _nombresVista[_filtroActual]!.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    letterSpacing: 1.1,
                  ),
                ),
                GestureDetector(
                  onTap: () => _mostrarFormulario(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: successVerde,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.add, size: 16, color: Colors.black),
                        SizedBox(width: 4),
                        Text(
                          "AÑADIR",
                          style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                    ),
                  )
                : _filteredItems.isEmpty
                    ? _buildEmptyState()
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: _filteredItems.length,
                        separatorBuilder: (context, index) => Divider(
                          color: Colors.white.withOpacity(0.05),
                          height: 1,
                        ),
                        itemBuilder: (context, i) => _itemRow(_filteredItems[i]),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltros() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: ['TODOS', 'SERVICIO', 'PRODUCTO'].map((t) {
          bool sel = _filtroActual == t;
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: InkWell(
              onTap: () {
                setState(() => _filtroActual = t);
                _aplicarFiltros();
              },
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: sel ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: sel ? AppColors.primary : Colors.white.withOpacity(0.05),
                  ),
                ),
                child: Text(
                  _nombresVista[t]!,
                  style: TextStyle(
                    color: sel ? Colors.black : Colors.white70,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _itemRow(CatalogoItem item) {
    double precioBs = item.precio * _tasaActual;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center, // Centrado vertical para alineación con botones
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
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                // --- INTEGRACIÓN DE LA DESCRIPCIÓN ---
                if (item.descripcion != null && item.descripcion!.isNotEmpty)
                  Text(
                    item.descripcion!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.4),
                      fontSize: 11,
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  item.tipo == 'SERVICIO' ? "Mano de Obra" : "Hardware",
                  style: TextStyle(
                    color: AppColors.primary.withOpacity(0.5),
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "\$${item.precio.toStringAsFixed(2)}",
                  style: const TextStyle(
                    color: successVerde,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  "Bs. ${precioBs.toStringAsFixed(2)}",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.4),
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(
              Icons.edit_outlined,
              size: 16,
              color: Colors.white24,
            ),
            onPressed: () => _mostrarFormulario(item: item),
            constraints: const BoxConstraints(),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.folder_open_rounded,
            size: 50,
            color: Colors.white.withOpacity(0.05),
          ),
          const SizedBox(height: 10),
          const Text(
            "No hay registros",
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }

  void _mostrarFormulario({CatalogoItem? item}) {
    final int? itemId = item?.id;
    if (item != null) {
      _nombreCtrl.text = item.nombre;
      _precioCtrl.text = item.precio.toString();
      _descCtrl.text = item.descripcion ?? "";
      _tipoSeleccionado = item.tipo;
    } else {
      _nombreCtrl.clear();
      _precioCtrl.clear();
      _descCtrl.clear();
      _tipoSeleccionado = 'SERVICIO';
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            top: 25,
            left: 25,
            right: 25,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                itemId == null ? "NUEVO REGISTRO" : "EDITAR REGISTRO",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 25),
              Row(
                children: [
                  _tipoBtn(
                    setModalState,
                    "SERVICIO",
                    Icons.handyman_outlined,
                  ),
                  const SizedBox(width: 10),
                  _tipoBtn(
                    setModalState,
                    "PRODUCTO",
                    Icons.inventory_2_outlined,
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _buildInput(
                _nombreCtrl,
                "Nombre",
                Icons.edit_note_rounded,
              ),
              _buildInput(
                _precioCtrl,
                "Precio base (\$)",
                Icons.attach_money_rounded,
                isNumber: true,
              ),
              _buildInput(
                _descCtrl,
                "Descripción / Notas técnicas",
                Icons.notes_rounded,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () => _handleSave(id: itemId),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: successVerde,
                    foregroundColor: Colors.black,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    "GUARDAR REGISTRO",
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
              if (itemId != null)
                TextButton(
                  onPressed: () => _confirmDelete(item!),
                  child: const Text(
                    "Eliminar Registro",
                    style: TextStyle(
                      color: AppColors.error,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tipoBtn(StateSetter setModalState, String tipo, IconData icon) {
    bool selected = _tipoSeleccionado == tipo;
    return Expanded(
      child: InkWell(
        onTap: () => setModalState(() => _tipoSeleccionado = tipo),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected ? successVerde : AppColors.bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? successVerde : Colors.white12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.black : Colors.white54,
              ),
              const SizedBox(width: 8),
              Text(
                _nombresVista[tipo]!,
                style: TextStyle(
                  color: selected ? Colors.black : Colors.white54,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInput(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    bool isNumber = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: ctrl,
        keyboardType: isNumber
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
          ),
          prefixIcon: Icon(icon, color: AppColors.primary, size: 20),
          filled: true,
          fillColor: AppColors.bg,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }

  Future<void> _handleSave({int? id}) async {
    if (_nombreCtrl.text.isEmpty || _precioCtrl.text.isEmpty) return;
    String precioTexto = _precioCtrl.text.replaceAll(',', '.');
    final itemParaGuardar = CatalogoItem(
      id: id ?? 0,
      nombre: _nombreCtrl.text,
      descripcion: _descCtrl.text,
      tipo: _tipoSeleccionado,
      precio: double.tryParse(precioTexto) ?? 0.0,
    );
    if (await _service.save(itemParaGuardar, id: id)) {
      if (mounted) Navigator.pop(context);
      _fetchData();
    }
  }

  void _confirmDelete(CatalogoItem item) {
    Navigator.pop(context);
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          "¿Eliminar?",
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          "Se borrará '${item.nombre}'.",
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text(
              "NO",
              style: TextStyle(color: Colors.white54),
            ),
          ),
          TextButton(
            onPressed: () async {
              if (await _service.delete(item.id)) {
                Navigator.pop(c);
                _fetchData();
              }
            },
            child: const Text(
              "SÍ, ELIMINAR",
              style: TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
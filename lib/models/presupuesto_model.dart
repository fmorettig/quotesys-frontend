class ItemCotizacion {
  final int catalogoId;
  final String nombre;
  final String? descripcion;
  int cantidad;
  double precioUnitario;

  ItemCotizacion({
    required this.catalogoId,
    required this.nombre,
    this.descripcion,
    required this.precioUnitario,
    this.cantidad = 1,
  });

  double get subtotal => precioUnitario * cantidad;

  Map<String, dynamic> toJson() => {
        "catalogo_id": catalogoId,
        "cantidad": cantidad,
        "precio_unitario_usd": precioUnitario,
        "subtotal_usd": subtotal,
        "descripcion": descripcion,
      };

  factory ItemCotizacion.fromJson(Map<String, dynamic> json) {
    // 1. Intentar detectar el nombre sin usar el campo 'descripcion'
    String nombreDetectado = "Producto";

    if (json['nombre'] != null && json['nombre'].toString().isNotEmpty) {
      nombreDetectado = json['nombre'];
    } 
    else if (json['catalogo'] != null && json['catalogo']['nombre'] != null) {
      nombreDetectado = json['catalogo']['nombre'];
    } 
    else if (json['nombre_item'] != null) {
      nombreDetectado = json['nombre_item'];
    }

    return ItemCotizacion(
      catalogoId: json['catalogo_id'] ?? 0,
      nombre: nombreDetectado,
      // 2. La descripción puede venir directamente o desde el catálogo anidado
      descripcion: json['descripcion']?.toString() ??
          (json['catalogo'] != null ? json['catalogo']['descripcion']?.toString() : null),
      cantidad: json['cantidad'] ?? 1,
      precioUnitario: (json['precio_unitario_usd'] as num?)?.toDouble() ?? 
                      (json['precio_unitario'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class Presupuesto {
  final int? id;
  final String? numeroControl;
  final int clienteId;
  final String? clienteNombre;
  final String? clienteTelefono;
  final String? clienteEmail;
  final String? clienteDireccion;
  final String concepto;
  final String? subConcepto; // Este es el que usas en el listado
  final double tasaBcv;
  final String estado;
  final List<ItemCotizacion> items;
  final DateTime? fechaCreacion;

  Presupuesto({
    this.id,
    this.numeroControl,
    required this.clienteId,
    this.clienteNombre,
    this.clienteTelefono,
    this.clienteEmail,
    this.clienteDireccion,
    required this.concepto,
    this.subConcepto,
    required this.tasaBcv,
    this.estado = "Enviado",
    required this.items,
    this.fechaCreacion,
  });

  double get totalUsd => items.fold(0.0, (sum, item) => sum + item.subtotal);
  double get totalBs => totalUsd * tasaBcv;

  Map<String, dynamic> toJson() => {
        "cliente_id": clienteId,
        "concepto": concepto,
        "sub_concepto": subConcepto,
        "tasa_bcv": tasaBcv,
        "total_usd": totalUsd,
        "total_bs": totalBs,
        "estado": estado,
        "items": items.map((i) => i.toJson()).toList(),
      };

  factory Presupuesto.fromJson(Map<String, dynamic> json) {
    String? nombreDelCliente;
    if (json['cliente_nombre'] != null && json['cliente_nombre'].toString().isNotEmpty) {
      nombreDelCliente = json['cliente_nombre'];
    } else if (json['cliente'] != null && json['cliente']['nombre'] != null) {
      nombreDelCliente = json['cliente']['nombre'];
    }

    return Presupuesto(
      id: json['id'],
      numeroControl: json['numero_control'] ?? "Q-2026-${(json['id'] ?? '0').toString().padLeft(4, '0')}",
      clienteId: json['cliente_id'] ?? 0,
      clienteNombre: nombreDelCliente ?? "Cliente #${json['cliente_id']}",
      clienteTelefono: json['cliente'] != null ? json['cliente']['telefono'] : null,
      clienteEmail: json['cliente'] != null ? json['cliente']['email'] : null,
      clienteDireccion: json['cliente'] != null ? json['cliente']['direccion'] : null,
      concepto: json['concepto'] ?? "Servicio Técnico",
      // IMPORTANTE: Verifica que el backend mande 'sub_concepto'
      subConcepto: json['sub_concepto']?.toString() ?? "",
      tasaBcv: (json['tasa_bcv'] as num?)?.toDouble() ?? 1.0,
      estado: json['estado'] ?? "Enviado",
      fechaCreacion: json['fecha_creacion'] != null 
          ? DateTime.parse(json['fecha_creacion']) 
          : DateTime.now(),
      items: (json['items'] as List?)
              ?.map((i) => ItemCotizacion.fromJson(i))
              .toList() ?? [],
    );
  }
}
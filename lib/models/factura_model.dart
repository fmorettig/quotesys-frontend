class Factura {
  final int id;
  final int presupuestoId;
  final String numeroFactura;
  final int clienteId;
  final double subtotalUsd;
  final double ivaUsd;
  final double totalUsd;
  final double tasaBcvMomento;
  final DateTime fechaEmision;
  final String? notasAdicionales;

  Factura({
    required this.id,
    required this.presupuestoId,
    required this.numeroFactura,
    required this.clienteId,
    required this.subtotalUsd,
    required this.ivaUsd,
    required this.totalUsd,
    required this.tasaBcvMomento,
    required this.fechaEmision,
    this.notasAdicionales,
  });

  factory Factura.fromJson(Map<String, dynamic> json) {
    return Factura(
      id: json['id'],
      presupuestoId: json['presupuesto_id'],
      numeroFactura: json['numero_factura'],
      clienteId: json['cliente_id'],
      subtotalUsd: (json['subtotal_usd'] as num).toDouble(),
      ivaUsd: (json['iva_usd'] as num).toDouble(),
      totalUsd: (json['total_usd'] as num).toDouble(),
      tasaBcvMomento: (json['tasa_bcv_momento'] as num).toDouble(),
      fechaEmision: DateTime.parse(json['fecha_emision']),
      notasAdicionales: json['notas_adicionales'],
    );
  }
}
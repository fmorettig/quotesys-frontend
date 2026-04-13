class CatalogoItem {
  final int id;
  final String nombre;
  final String? descripcion;
  final String tipo; // SERVICIO o PRODUCTO
  final double precio;

  CatalogoItem({
    required this.id,
    required this.nombre,
    this.descripcion,
    required this.tipo,
    required this.precio,
  });

  // Constructor para convertir de JSON (Mapa) a Objeto
  factory CatalogoItem.fromJson(Map<String, dynamic> json) {
    return CatalogoItem(
      id: json['id'],
      nombre: json['nombre'],
      descripcion: json['descripcion'],
      tipo: json['tipo'],
      precio: (json['precio'] as num).toDouble(),
    );
  }

  // Método para convertir de Objeto a JSON (para enviar al Backend)
  Map<String, dynamic> toJson() => {
    "nombre": nombre,
    "descripcion": descripcion,
    "tipo": tipo,
    "precio": precio,
    "costo": 0.0, // Manteniendo compatibilidad con tu backend
    "moneda": "USD"
  };
}
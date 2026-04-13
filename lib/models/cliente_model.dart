class Cliente {
  final int id;
  final String nombre;
  final String? telefono;
  final String? email;
  final String? direccion;
  // NUEVOS CAMPOS PARA EL HISTORIAL
  final int? totalServicios; 
  final String? ultimoServicio;

  Cliente({
    required this.id,
    required this.nombre,
    this.telefono,
    this.email,
    this.direccion,
    this.totalServicios,
    this.ultimoServicio,
  });

  factory Cliente.fromJson(Map<String, dynamic> json) {
    return Cliente(
      id: json['id'],
      nombre: json['nombre'],
      telefono: json['telefono'],
      email: json['email'],
      direccion: json['direccion'],
      // Mapeamos lo que venga del backend (asegúrate que tu API los envíe)
      totalServicios: json['total_servicios'] ?? 0,
      ultimoServicio: json['ultimo_servicio'] ?? "Sin fecha",
    );
  }

  Map<String, dynamic> toJson() => {
    "nombre": nombre,
    "telefono": telefono,
    "email": email,
    "direccion": direccion,
  };
}
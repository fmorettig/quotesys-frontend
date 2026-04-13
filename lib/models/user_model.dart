class Usuario {
  final int? id;
  final String nombre;
  final String usuario;
  final String contrasena;

  Usuario({this.id, required this.nombre, required this.usuario, required this.contrasena});

  Map<String, dynamic> toMap() {
    return {'id': id, 'nombre': nombre, 'usuario': usuario, 'contrasena': contrasena};
  }
}
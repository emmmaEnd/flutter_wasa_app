class User {
  final int? idUsuario;
  final String nombre;
  final String email;
  final String clave;
  final String? foto;
  final String? fechaUltimoAcceso;

  User({
    this.idUsuario,
    required this.nombre,
    required this.email,
    required this.clave,
    this.foto,
    this.fechaUltimoAcceso,
  });

  Map<String, dynamic> toMap() => {
    'id_usuario': idUsuario,
    'nombre': nombre,
    'email': email,
    'clave': clave,
    'foto': foto,
    'fecha_ultimo_acceso': fechaUltimoAcceso,
  };

  factory User.fromMap(Map<String, dynamic> m) => User(
    idUsuario: m['id_usuario'] as int?,
    nombre: m['nombre'] as String,
    email: m['email'] as String,
    clave: m['clave'] as String,
    foto: m['foto'] as String?,
    fechaUltimoAcceso: m['fecha_ultimo_acceso'] as String?,
  );
}

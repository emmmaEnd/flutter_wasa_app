class Order {
  final int? idOrden;
  final int idUsuario;
  final String fechaIso;
  final String? tipoEntrega; // pickup | delivery
  final String? direccion;
  final String? metodoPago;
  final double subtotal;
  final double vat;
  final double total;
  final String? estado; // paid

  Order({
    this.idOrden,
    required this.idUsuario,
    required this.fechaIso,
    this.tipoEntrega,
    this.direccion,
    this.metodoPago,
    required this.subtotal,
    required this.vat,
    required this.total,
    this.estado = 'paid',
  });

  Map<String, dynamic> toMap() => {
    'id_orden': idOrden,
    'id_usuario': idUsuario,
    'fecha': fechaIso,
    'tipo_entrega': tipoEntrega,
    'direccion': direccion,
    'metodo_pago': metodoPago,
    'subtotal': subtotal,
    'vat': vat,
    'total': total,
    'estado': estado,
  };
}

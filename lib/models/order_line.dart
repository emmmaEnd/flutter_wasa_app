class OrderLine {
  final int idProducto;
  final String nombre;
  final String imagen;
  final double precio;
  final int cantidad;

  OrderLine({
    required this.idProducto,
    required this.nombre,
    required this.imagen,
    required this.precio,
    required this.cantidad,
  });

  double get subtotal => precio * cantidad;
}

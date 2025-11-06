class CartItem {
  final int idCarrito;
  final int idProducto;
  final String nombre;
  final String imagen;
  final double price;
  final int cantidad;

  CartItem({
    required this.idCarrito,
    required this.idProducto,
    required this.nombre,
    required this.imagen,
    required this.price,
    required this.cantidad,
  });

  double get total => price * cantidad;
}

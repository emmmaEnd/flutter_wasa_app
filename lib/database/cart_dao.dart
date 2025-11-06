import 'package:sqflite/sqflite.dart';
import '../models/product.dart';
import '../models/cart_item.dart';
import 'db_helper.dart';
import 'product_dao.dart';

class CartDao {
  final _db = DBHelper();
  final _productDao = ProductDao();

  Future<void> addProduct(Product p, {int qty = 1}) async {
    final Database db = await _db.database;
    final int idProducto = await _productDao.ensureProduct(p);

    final existing = await db.query(
      'tbl_carrito',
      where: 'id_producto = ?',
      whereArgs: [idProducto],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      final currentQty = existing.first['cantidad'] as int;
      await db.update(
        'tbl_carrito',
        {'cantidad': currentQty + qty},
        where: 'id_producto = ?',
        whereArgs: [idProducto],
      );
    } else {
      await db.insert('tbl_carrito', {
        'id_producto': idProducto,
        'cantidad': qty,
      });
    }
  }

  Future<void> increment(int idProducto) async {
    final Database db = await _db.database;
    await db.rawUpdate('''
      UPDATE tbl_carrito SET cantidad = cantidad + 1 WHERE id_producto = ?
    ''', [idProducto]);
  }

  Future<void> decrementOrRemove(int idProducto) async {
    final Database db = await _db.database;
    final r = await db.query('tbl_carrito', where: 'id_producto = ?', whereArgs: [idProducto], limit: 1);
    if (r.isEmpty) return;
    final qty = r.first['cantidad'] as int;
    if (qty <= 1) {
      await db.delete('tbl_carrito', where: 'id_producto = ?', whereArgs: [idProducto]);
    } else {
      await db.update('tbl_carrito', {'cantidad': qty - 1}, where: 'id_producto = ?', whereArgs: [idProducto]);
    }
  }

  Future<List<CartItem>> getItems() async {
    final Database db = await _db.database;
    final r = await db.rawQuery('''
      SELECT c.id_carrito, c.id_producto, c.cantidad,
             p.nombre, p.imagen, p.price
      FROM tbl_carrito c
      JOIN tbl_productos p ON p.id_producto = c.id_producto
      ORDER BY p.nombre ASC
    ''');
    return r.map((e) => CartItem(
      idCarrito: e['id_carrito'] as int,
      idProducto: e['id_producto'] as int,
      nombre: e['nombre'] as String,
      imagen: (e['imagen'] as String?) ?? 'assets/noimage.png',
      price: (e['price'] as num).toDouble(),
      cantidad: (e['cantidad'] as int),
    )).toList();
  }

  Future<double> getSubtotal() async {
    final Database db = await _db.database;
    final r = await db.rawQuery('''
      SELECT SUM(c.cantidad * p.price) AS subtotal
      FROM tbl_carrito c
      JOIN tbl_productos p ON p.id_producto = c.id_producto
    ''');
    final v = r.first['subtotal'];
    if (v == null) return 0.0;
    return (v as num).toDouble();
  }

  Future<int> clear() async {
    final db = await _db.database;
    return db.delete('tbl_carrito');
  }

}

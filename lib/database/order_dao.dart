import 'package:sqflite/sqflite.dart';
import 'db_helper.dart';
import '../models/order.dart';
import '../models/order_line.dart';

class OrderDao {
  final _db = DBHelper();

  // Crea orden + detalle en transacción
  Future<int> createOrder({
    required Order header,
    required List<OrderLine> lines,
  }) async {
    final db = await _db.database;
    return db.transaction<int>((txn) async {
      final idOrden = await txn.insert('tbl_ordenes', header.toMap());
      for (final l in lines) {
        await txn.insert('tbl_detalle_orden', {
          'id_orden': idOrden,
          'id_producto': l.idProducto,
          'cantidad': l.cantidad,
          'precio_unitario': l.precio,
          'subtotal': l.subtotal,
        });
      }
      return idOrden;
    });
  }

  // ---- Historial para calendario ----

  /// Cuenta órdenes por día (yyyy-MM-dd) en un rango [fromYmd..toYmd]
  Future<Map<String, int>> countByDay({
    required int idUsuario,
    required String fromYmd,
    required String toYmd,
  }) async {
    final db = await _db.database;
    final r = await db.rawQuery('''
      SELECT substr(fecha,1,10) AS ymd, COUNT(*) AS c
      FROM tbl_ordenes
      WHERE id_usuario = ? AND substr(fecha,1,10) BETWEEN ? AND ?
      GROUP BY ymd
    ''', [idUsuario, fromYmd, toYmd]);
    return {
      for (final row in r) (row['ymd'] as String): (row['c'] as int),
    };
  }

  /// Lista órdenes del usuario en una fecha exacta (yyyy-MM-dd)
  Future<List<Map<String, dynamic>>> listByDay({
    required int idUsuario,
    required String ymd,
  }) async {
    final db = await _db.database;
    final rows = await db.rawQuery('''
      SELECT 
        o.id_orden,
        o.fecha,
        o.tipo_entrega,
        o.direccion,
        o.metodo_pago,
        o.subtotal,
        o.vat,
        o.total,
        o.estado
      FROM tbl_ordenes o
      WHERE o.id_usuario = ? AND substr(o.fecha,1,10) = ?
      ORDER BY o.id_orden DESC
    ''', [idUsuario, ymd]);
    return rows;
  }

  /// Líneas de una orden (con nombre/imagen de producto)
  Future<List<Map<String, dynamic>>> linesOfOrder(int idOrden) async {
    final db = await _db.database;
    final rows = await db.rawQuery('''
      SELECT 
        d.id_detalle,
        d.id_producto,
        p.nombre AS nombre,
        p.imagen AS imagen,
        d.cantidad,
        d.precio_unitario,
        d.subtotal
      FROM tbl_detalle_orden d
      JOIN tbl_productos p ON p.id_producto = d.id_producto
      WHERE d.id_orden = ?
      ORDER BY d.id_detalle ASC
    ''', [idOrden]);
    return rows;
  }
}

import 'package:sqflite/sqflite.dart';
import '../models/product.dart';
import 'db_helper.dart';

class ProductDao {
  final _db = DBHelper();

  Future<int> _insertFromProduct(Product p) async {
    final Database db = await _db.database;
    return db.insert('tbl_productos', {
      'nombre': p.name,
      'imagen': p.image,
      'old_price': p.oldPrice,
      'price': p.price,
      'rating': p.rating,
      'stars': p.stars,
      'descripcion': p.description,
    });
  }

  Future<int?> _getIdByName(String name) async {
    final Database db = await _db.database;
    final r = await db.query(
      'tbl_productos',
      columns: ['id_producto'],
      where: 'nombre = ?',
      whereArgs: [name],
      limit: 1,
    );
    if (r.isEmpty) return null;
    return r.first['id_producto'] as int;
  }

  /// Asegura que el producto exista y devuelve su id_producto.
  Future<int> ensureProduct(Product p) async {
    final id = await _getIdByName(p.name);
    if (id != null) return id;
    return _insertFromProduct(p);
  }

  Future<List<Product>> getAll() async {
    final Database db = await _db.database;
    final r = await db.query('tbl_productos', orderBy: 'nombre ASC');
    return r.map((e) => Product(
      name: e['nombre'] as String,
      image: (e['imagen'] as String?) ?? 'assets/noimage.png',
      oldPrice: (e['old_price'] as num?)?.toDouble() ?? (e['price'] as num).toDouble(),
      price: (e['price'] as num).toDouble(),
      rating: (e['rating'] as int?) ?? 0,
      stars: (e['stars'] as num?)?.toDouble() ?? 0.0,
      description: (e['descripcion'] as String?) ?? '',
    )).toList();
  }
  // Otros métodos relacionados con productos
    Future<void> _ensureFavoritesTable() async {
    final Database db = await _db.database;
    await db.execute('''
      CREATE TABLE IF NOT EXISTS tbl_favoritos(
        id_usuario  INTEGER NOT NULL,
        id_producto INTEGER NOT NULL,
        PRIMARY KEY (id_usuario, id_producto)
      )
    ''');
  }

  Future<bool> isFavorite(int idUsuario, Product p) async {
    await _ensureFavoritesTable();
    final int idProducto = await ensureProduct(p);
    final Database db = await _db.database;
    final r = await db.query(
      'tbl_favoritos',
      where: 'id_usuario = ? AND id_producto = ?',
      whereArgs: [idUsuario, idProducto],
      limit: 1,
    );
    return r.isNotEmpty;
  }

  Future<void> setFavorite(int idUsuario, Product p, bool value) async {
    await _ensureFavoritesTable();
    final int idProducto = await ensureProduct(p);
    final Database db = await _db.database;

    if (value) {
      await db.insert(
        'tbl_favoritos',
        {'id_usuario': idUsuario, 'id_producto': idProducto},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    } else {
      await db.delete(
        'tbl_favoritos',
        where: 'id_usuario = ? AND id_producto = ?',
        whereArgs: [idUsuario, idProducto],
      );
    }
  }

  /// (Opcional) Obtener todos los productos marcando isFavorite para un usuario.
  Future<List<Product>> getAllWithFavorites(int idUsuario) async {
    final Database db = await _db.database;
    await _ensureFavoritesTable();
    final r = await db.rawQuery('''
      SELECT p.*,
             CASE WHEN f.id_producto IS NULL THEN 0 ELSE 1 END AS is_fav
      FROM tbl_productos p
      LEFT JOIN tbl_favoritos f
        ON f.id_producto = p.id_producto AND f.id_usuario = ?
      ORDER BY p.nombre ASC
    ''', [idUsuario]);

    return r.map((e) => Product(
      name: e['nombre'] as String,
      image: (e['imagen'] as String?) ?? 'assets/noimage.png',
      oldPrice: (e['old_price'] as num?)?.toDouble() ?? (e['price'] as num).toDouble(),
      price: (e['price'] as num).toDouble(),
      rating: (e['rating'] as int?) ?? 0,
      stars: (e['stars'] as num?)?.toDouble() ?? 0.0,
      description: (e['descripcion'] as String?) ?? '',
      isFavorite: ((e['is_fav'] as int?) ?? 0) == 1,
    )).toList();
  }

}


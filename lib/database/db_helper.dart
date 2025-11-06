import 'dart:async';
import 'dart:io';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

class DBHelper {
  static const _dbName = 'cafi.db';
  static const _dbVersion = 2; // ⬅️ subimos versión para crear tablas de órdenes

  static Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _init();
    return _db!;
  }

  Future<Database> _init() async {
    final Directory dir = await getApplicationDocumentsDirectory();
    final String path = join(dir.path, _dbName);
    return openDatabase(
      path,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  FutureOr<void> _onCreate(Database db, int version) async {
    // ───── Usuarios
    await db.execute('''
      CREATE TABLE tbl_usuarios(
        id_usuario INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        clave TEXT NOT NULL,
        foto TEXT,
        fecha_ultimo_acceso TEXT
      )
    ''');

    // ───── Productos (catálogo)
    await db.execute('''
      CREATE TABLE tbl_productos(
        id_producto INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL UNIQUE,
        imagen TEXT,
        old_price REAL,
        price REAL NOT NULL,
        rating INTEGER DEFAULT 0,
        stars REAL DEFAULT 0,
        descripcion TEXT
      )
    ''');

    // ───── Carrito
    await db.execute('''
      CREATE TABLE tbl_carrito(
        id_carrito INTEGER PRIMARY KEY AUTOINCREMENT,
        id_producto INTEGER NOT NULL,
        cantidad INTEGER NOT NULL DEFAULT 1,
        UNIQUE(id_producto),
        FOREIGN KEY (id_producto) REFERENCES tbl_productos(id_producto) ON DELETE CASCADE
      )
    ''');

    // ───── Órdenes (encabezado)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS tbl_ordenes(
        id_orden INTEGER PRIMARY KEY AUTOINCREMENT,
        id_usuario INTEGER NOT NULL,
        fecha TEXT NOT NULL,           -- ISO8601
        tipo_entrega TEXT,             -- 'pickup' | 'delivery'
        direccion TEXT,
        metodo_pago TEXT,              -- 'ABA BANK', etc.
        subtotal REAL NOT NULL,
        vat REAL NOT NULL,
        total REAL NOT NULL,
        estado TEXT DEFAULT 'paid',
        FOREIGN KEY (id_usuario) REFERENCES tbl_usuarios(id_usuario) ON DELETE CASCADE
      )
    ''');

    // ───── Órdenes (detalle)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS tbl_detalle_orden(
        id_detalle INTEGER PRIMARY KEY AUTOINCREMENT,
        id_orden INTEGER NOT NULL,
        id_producto INTEGER NOT NULL,
        cantidad INTEGER NOT NULL,
        precio_unitario REAL NOT NULL,
        subtotal REAL NOT NULL,
        FOREIGN KEY (id_orden) REFERENCES tbl_ordenes(id_orden) ON DELETE CASCADE,
        FOREIGN KEY (id_producto) REFERENCES tbl_productos(id_producto) ON DELETE CASCADE
      )
    ''');
  }

  FutureOr<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS tbl_ordenes(
          id_orden INTEGER PRIMARY KEY AUTOINCREMENT,
          id_usuario INTEGER NOT NULL,
          fecha TEXT NOT NULL,
          tipo_entrega TEXT,
          direccion TEXT,
          metodo_pago TEXT,
          subtotal REAL NOT NULL,
          vat REAL NOT NULL,
          total REAL NOT NULL,
          estado TEXT DEFAULT 'paid',
          FOREIGN KEY (id_usuario) REFERENCES tbl_usuarios(id_usuario) ON DELETE CASCADE
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS tbl_detalle_orden(
          id_detalle INTEGER PRIMARY KEY AUTOINCREMENT,
          id_orden INTEGER NOT NULL,
          id_producto INTEGER NOT NULL,
          cantidad INTEGER NOT NULL,
          precio_unitario REAL NOT NULL,
          subtotal REAL NOT NULL,
          FOREIGN KEY (id_orden) REFERENCES tbl_ordenes(id_orden) ON DELETE CASCADE,
          FOREIGN KEY (id_producto) REFERENCES tbl_productos(id_producto) ON DELETE CASCADE
        )
      ''');
    }
  }
}

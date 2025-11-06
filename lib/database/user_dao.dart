import 'package:sqflite/sqflite.dart';
import '../models/user.dart';
import 'db_helper.dart';

class UserDao {
  final _db = DBHelper();

  Future<bool> existsByEmail(String email) async {
    final Database db = await _db.database;
    final r = await db.query('tbl_usuarios', where: 'email = ?', whereArgs: [email]);
    return r.isNotEmpty;
  }

  Future<int> insert(User u) async {
    final Database db = await _db.database;
    return db.insert('tbl_usuarios', u.toMap());
  }

  Future<User?> authenticate(String email, String clave) async {
    final Database db = await _db.database;
    final r = await db.query(
      'tbl_usuarios',
      where: 'email = ? AND clave = ?',
      whereArgs: [email, clave],
      limit: 1,
    );
    if (r.isEmpty) return null;
    return User.fromMap(r.first);
  }

  Future<void> touchLastAccess(int idUsuario) async {
    final Database db = await _db.database;
    await db.update(
      'tbl_usuarios',
      {'fecha_ultimo_acceso': DateTime.now().toIso8601String()},
      where: 'id_usuario = ?',
      whereArgs: [idUsuario],
    );
  }
  //Otros métodos relacionados con usuarios
  Future<User?> getLastAccessUser() async {
    final Database db = await _db.database;
    final r = await db.query(
      'tbl_usuarios',
      orderBy: 'datetime(fecha_ultimo_acceso) DESC',
      limit: 1,
    );
    if (r.isEmpty) return null;
    return User.fromMap(r.first);
  }

}

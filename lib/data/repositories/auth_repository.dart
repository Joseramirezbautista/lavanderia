import '../datasources/database_helper.dart';

class AuthRepository {
  final _db = DatabaseHelper.instance;

  Future<Map<String, dynamic>?> login(String usuario, String password) async {
    final db = await _db.database;
    final maps = await db.query(
      'usuarios',
      where: 'usuario = ? AND password = ?',
      whereArgs: [usuario.trim(), password],
    );
    if (maps.isEmpty) return null;
    return maps.first;
  }
}

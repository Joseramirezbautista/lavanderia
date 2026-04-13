import 'package:uuid/uuid.dart';
import '../datasources/database_helper.dart';
import '../models/cliente.dart';

class ClientesRepository {
  final _db = DatabaseHelper.instance;
  final _uuid = const Uuid();

  Future<List<Cliente>> getAll() async {
    final db = await _db.database;
    final maps = await db.query('clientes', orderBy: 'numero ASC');
    return maps.map(Cliente.fromMap).toList();
  }

  Future<Cliente?> getById(String id) async {
    final db = await _db.database;
    final maps = await db.query('clientes', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Cliente.fromMap(maps.first);
  }

  Future<Cliente?> getByNumero(int numero) async {
    final db = await _db.database;
    final maps =
        await db.query('clientes', where: 'numero = ?', whereArgs: [numero]);
    if (maps.isEmpty) return null;
    return Cliente.fromMap(maps.first);
  }

  Future<List<Cliente>> buscar(String query) async {
    final db = await _db.database;
    final q = '%${query.toLowerCase()}%';
    final maps = await db.rawQuery(
      '''SELECT * FROM clientes
         WHERE LOWER(nombre) LIKE ? OR telefono LIKE ? OR CAST(numero AS TEXT) LIKE ?
         ORDER BY numero ASC''',
      [q, q, q],
    );
    return maps.map(Cliente.fromMap).toList();
  }

  Future<int> _siguienteNumero() async {
    final db = await _db.database;
    final result = await db.rawQuery(
        'SELECT COALESCE(MAX(numero), 0) + 1 AS siguiente FROM clientes');
    return result.first['siguiente'] as int;
  }

  Future<Cliente> create({
    required String nombre,
    required String telefono,
    String? direccion,
  }) async {
    final numero = await _siguienteNumero();
    final cliente = Cliente(
      id: _uuid.v4(),
      numero: numero,
      nombre: nombre,
      telefono: telefono,
      direccion: direccion,
    );
    final db = await _db.database;
    await db.insert('clientes', cliente.toMap());
    return cliente;
  }

  Future<void> update(Cliente cliente) async {
    final db = await _db.database;
    await db.update(
      'clientes',
      cliente.toMap(),
      where: 'id = ?',
      whereArgs: [cliente.id],
    );
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete('clientes', where: 'id = ?', whereArgs: [id]);
  }
}

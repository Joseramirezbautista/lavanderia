import 'package:uuid/uuid.dart';
import '../datasources/database_helper.dart';
import '../models/servicio.dart';

class ServiciosRepository {
  final _db = DatabaseHelper.instance;
  final _uuid = const Uuid();

  Future<List<Servicio>> getAll() async {
    final db = await _db.database;
    final maps = await db.query('servicios', orderBy: 'nombre ASC');
    return maps.map(Servicio.fromMap).toList();
  }

  Future<Servicio> create({
    required String nombre,
    required double precio,
    required UnidadServicio unidad,
  }) async {
    final servicio = Servicio(
      id: _uuid.v4(),
      nombre: nombre,
      precio: precio,
      unidad: unidad,
    );
    final db = await _db.database;
    await db.insert('servicios', servicio.toMap());
    return servicio;
  }

  Future<void> update(Servicio servicio) async {
    final db = await _db.database;
    await db.update(
      'servicios',
      servicio.toMap(),
      where: 'id = ?',
      whereArgs: [servicio.id],
    );
  }

  Future<void> delete(String id) async {
    final db = await _db.database;
    await db.delete('servicios', where: 'id = ?', whereArgs: [id]);
  }
}

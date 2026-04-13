import 'package:uuid/uuid.dart';
import '../datasources/database_helper.dart';
import '../models/pago.dart';

class PagosRepository {
  final _db = DatabaseHelper.instance;
  final _uuid = const Uuid();

  Future<List<Pago>> getByPedido(String pedidoId) async {
    final db = await _db.database;
    final maps = await db.query(
      'pagos',
      where: 'pedidoId = ?',
      whereArgs: [pedidoId],
      orderBy: 'fecha ASC',
    );
    return maps.map(Pago.fromMap).toList();
  }

  Future<List<Pago>> getByFecha(DateTime fecha) async {
    final db = await _db.database;
    final inicio = DateTime(fecha.year, fecha.month, fecha.day)
        .toIso8601String()
        .substring(0, 10);
    final maps = await db.rawQuery(
      "SELECT * FROM pagos WHERE fecha LIKE '$inicio%' ORDER BY fecha ASC",
    );
    return maps.map(Pago.fromMap).toList();
  }

  Future<Pago> registrar({
    required String pedidoId,
    required double monto,
    required MetodoPago metodo,
    String? nota,
  }) async {
    final pago = Pago(
      id: _uuid.v4(),
      pedidoId: pedidoId,
      monto: monto,
      fecha: DateTime.now(),
      metodo: metodo,
      nota: nota,
      verificado: metodo == MetodoPago.efectivo, // efectivo siempre verificado
    );
    final db = await _db.database;
    await db.insert('pagos', pago.toMap());
    return pago;
  }

  Future<void> marcarVerificado(String pagoId) async {
    final db = await _db.database;
    await db.update(
      'pagos',
      {'verificado': 1},
      where: 'id = ?',
      whereArgs: [pagoId],
    );
  }

  Future<void> eliminar(String pagoId) async {
    final db = await _db.database;
    await db.delete('pagos', where: 'id = ?', whereArgs: [pagoId]);
  }
}

import 'package:uuid/uuid.dart';
import '../datasources/database_helper.dart';
import '../models/pedido.dart';

class PedidosRepository {
  final _db = DatabaseHelper.instance;
  final _uuid = const Uuid();

  Future<List<Pedido>> getAll() async {
    final db = await _db.database;
    final pedidoMaps = await db.query('pedidos', orderBy: 'numero DESC');
    final pedidos = <Pedido>[];
    for (final map in pedidoMaps) {
      final itemMaps = await db.query(
        'items_pedido',
        where: 'pedidoId = ?',
        whereArgs: [map['id']],
      );
      pedidos.add(_fromMaps(map, itemMaps));
    }
    return pedidos;
  }

  Future<List<Pedido>> getByEstado(EstadoPedido estado) async {
    final db = await _db.database;
    final pedidoMaps = await db.query(
      'pedidos',
      where: 'estado = ?',
      whereArgs: [estado.index],
      orderBy: 'numero DESC',
    );
    final pedidos = <Pedido>[];
    for (final map in pedidoMaps) {
      final itemMaps = await db.query(
        'items_pedido',
        where: 'pedidoId = ?',
        whereArgs: [map['id']],
      );
      pedidos.add(_fromMaps(map, itemMaps));
    }
    return pedidos;
  }

  Future<int> _siguienteNumero() async {
    final db = await _db.database;
    final result =
        await db.rawQuery('SELECT COALESCE(MAX(numero), 0) + 1 AS siguiente FROM pedidos');
    return result.first['siguiente'] as int;
  }

  Future<Pedido> create({
    required String clienteId,
    required String clienteNombre,
    required List<ItemPedido> items,
    String? observaciones,
  }) async {
    final db = await _db.database;
    final numero = await _siguienteNumero();

    final pedido = Pedido(
      id: _uuid.v4(),
      numero: numero,
      clienteId: clienteId,
      clienteNombre: clienteNombre,
      fechaIngreso: DateTime.now(),
      estado: EstadoPedido.recibido,
      items: items,
      observaciones: observaciones,
    );

    await db.transaction((txn) async {
      await txn.insert('pedidos', {
        'id': pedido.id,
        'numero': pedido.numero,
        'clienteId': pedido.clienteId,
        'clienteNombre': pedido.clienteNombre,
        'fechaIngreso': pedido.fechaIngreso.toIso8601String(),
        'fechaEntrega': pedido.fechaEntrega?.toIso8601String(),
        'estado': pedido.estado.index,
        'observaciones': pedido.observaciones,
      });
      for (final item in pedido.items) {
        await txn.insert('items_pedido', {
          ...item.toMap(),
          'pedidoId': pedido.id,
        });
      }
    });
    return pedido;
  }

  Future<void> updateEstado(String pedidoId, EstadoPedido estado) async {
    final db = await _db.database;
    await db.update(
      'pedidos',
      {
        'estado': estado.index,
        if (estado == EstadoPedido.entregado)
          'fechaEntrega': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [pedidoId],
    );
  }

  Pedido _fromMaps(
    Map<String, dynamic> pedidoMap,
    List<Map<String, dynamic>> itemMaps,
  ) =>
      Pedido(
        id: pedidoMap['id'] as String,
        numero: (pedidoMap['numero'] as int?) ?? 0,
        clienteId: pedidoMap['clienteId'] as String,
        clienteNombre: pedidoMap['clienteNombre'] as String,
        fechaIngreso: DateTime.parse(pedidoMap['fechaIngreso'] as String),
        fechaEntrega: pedidoMap['fechaEntrega'] != null
            ? DateTime.parse(pedidoMap['fechaEntrega'] as String)
            : null,
        estado: EstadoPedido.values[pedidoMap['estado'] as int],
        items: itemMaps.map(ItemPedido.fromMap).toList(),
        observaciones: pedidoMap['observaciones'] as String?,
      );
}

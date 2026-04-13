import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/pedido.dart';

class PedidosRepository {
  final _col = FirebaseFirestore.instance.collection('pedidos');

  Future<List<Pedido>> getAll() async {
    final snap = await _col.orderBy('numero', descending: true).get();
    return snap.docs.map(_fromDoc).toList();
  }

  Future<List<Pedido>> getByEstado(EstadoPedido estado) async {
    final snap = await _col
        .where('estado', isEqualTo: estado.index)
        .get();
    final pedidos = snap.docs.map(_fromDoc).toList();
    pedidos.sort((a, b) => b.numero.compareTo(a.numero));
    return pedidos;
  }

  Future<int> _siguienteNumero() async {
    final snap =
        await _col.orderBy('numero', descending: true).limit(1).get();
    if (snap.docs.isEmpty) return 1;
    return (snap.docs.first.data()['numero'] as int) + 1;
  }

  Future<Pedido> create({
    required String clienteId,
    required String clienteNombre,
    required List<ItemPedido> items,
    String? observaciones,
  }) async {
    final numero = await _siguienteNumero();
    final ref = _col.doc();
    final pedido = Pedido(
      id: ref.id,
      numero: numero,
      clienteId: clienteId,
      clienteNombre: clienteNombre,
      fechaIngreso: DateTime.now(),
      estado: EstadoPedido.recibido,
      items: items,
      observaciones: observaciones,
    );
    await ref.set({
      'numero': pedido.numero,
      'clienteId': pedido.clienteId,
      'clienteNombre': pedido.clienteNombre,
      'fechaIngreso': pedido.fechaIngreso.toIso8601String(),
      'fechaEntrega': pedido.fechaEntrega?.toIso8601String(),
      'estado': pedido.estado.index,
      'observaciones': pedido.observaciones,
      'items': pedido.items.map((i) => i.toMap()).toList(),
    });
    return pedido;
  }

  Future<void> updateEstado(String pedidoId, EstadoPedido estado) async {
    await _col.doc(pedidoId).update({
      'estado': estado.index,
      if (estado == EstadoPedido.entregado)
        'fechaEntrega': DateTime.now().toIso8601String(),
    });
  }

  Pedido _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    final itemsList = (d['items'] as List<dynamic>? ?? [])
        .map((e) => ItemPedido.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    return Pedido(
      id: doc.id,
      numero: (d['numero'] as int?) ?? 0,
      clienteId: d['clienteId'] as String,
      clienteNombre: d['clienteNombre'] as String,
      fechaIngreso: DateTime.parse(d['fechaIngreso'] as String),
      fechaEntrega: d['fechaEntrega'] != null
          ? DateTime.parse(d['fechaEntrega'] as String)
          : null,
      estado: EstadoPedido.values[d['estado'] as int],
      items: itemsList,
      observaciones: d['observaciones'] as String?,
    );
  }
}

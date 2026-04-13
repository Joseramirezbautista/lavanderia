import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/pago.dart';

class PagosRepository {
  final _col = FirebaseFirestore.instance.collection('pagos');

  Future<List<Pago>> getByPedido(String pedidoId) async {
    final snap = await _col
        .where('pedidoId', isEqualTo: pedidoId)
        .get();
    final pagos = snap.docs.map(_fromDoc).toList();
    pagos.sort((a, b) => a.fecha.compareTo(b.fecha));
    return pagos;
  }

  Future<List<Pago>> getByFecha(DateTime fecha) async {
    final inicio = DateTime(fecha.year, fecha.month, fecha.day);
    final fin = inicio.add(const Duration(days: 1));
    final snap = await _col
        .where('fecha', isGreaterThanOrEqualTo: inicio.toIso8601String())
        .where('fecha', isLessThan: fin.toIso8601String())
        .orderBy('fecha')
        .get();
    return snap.docs.map(_fromDoc).toList();
  }

  Future<Pago> registrar({
    required String pedidoId,
    required double monto,
    required MetodoPago metodo,
    String? nota,
  }) async {
    final ref = _col.doc();
    final pago = Pago(
      id: ref.id,
      pedidoId: pedidoId,
      monto: monto,
      fecha: DateTime.now(),
      metodo: metodo,
      nota: nota,
      verificado: metodo == MetodoPago.efectivo,
    );
    await ref.set({
      'pedidoId': pago.pedidoId,
      'monto': pago.monto,
      'fecha': pago.fecha.toIso8601String(),
      'metodo': pago.metodo.index,
      'nota': pago.nota,
      'verificado': pago.verificado,
    });
    return pago;
  }

  Future<void> marcarVerificado(String pagoId) async {
    await _col.doc(pagoId).update({'verificado': true});
  }

  Future<void> eliminar(String pagoId) async {
    await _col.doc(pagoId).delete();
  }

  Pago _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return Pago(
      id: doc.id,
      pedidoId: d['pedidoId'] as String,
      monto: (d['monto'] as num).toDouble(),
      fecha: DateTime.parse(d['fecha'] as String),
      metodo: MetodoPago.values[d['metodo'] as int],
      nota: d['nota'] as String?,
      verificado: d['verificado'] as bool? ?? false,
    );
  }
}

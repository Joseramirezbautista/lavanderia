import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/servicio.dart';

class ServiciosRepository {
  final _col = FirebaseFirestore.instance.collection('servicios');

  Future<List<Servicio>> getAll() async {
    final snap = await _col.orderBy('nombre').get();
    return snap.docs
        .map((d) => Servicio.fromMap({'id': d.id, ...d.data()}))
        .toList();
  }

  Future<Servicio> create({
    required String nombre,
    required double precio,
    required UnidadServicio unidad,
  }) async {
    final ref = _col.doc();
    final servicio = Servicio(
      id: ref.id,
      nombre: nombre,
      precio: precio,
      unidad: unidad,
    );
    final data = servicio.toMap();
    data.remove('id');
    await ref.set(data);
    return servicio;
  }

  Future<void> update(Servicio servicio) async {
    final data = servicio.toMap();
    data.remove('id');
    await _col.doc(servicio.id).update(data);
  }

  Future<void> delete(String id) async {
    await _col.doc(id).delete();
  }
}

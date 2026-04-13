import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/cliente.dart';

class ClientesRepository {
  final _col = FirebaseFirestore.instance.collection('clientes');

  Future<List<Cliente>> getAll() async {
    final snap = await _col.orderBy('numero').get();
    return snap.docs.map((d) => Cliente.fromMap({'id': d.id, ...d.data()})).toList();
  }

  Future<Cliente?> getById(String id) async {
    final doc = await _col.doc(id).get();
    if (!doc.exists) return null;
    return Cliente.fromMap({'id': doc.id, ...doc.data()!});
  }

  Future<Cliente?> getByNumero(int numero) async {
    final snap = await _col.where('numero', isEqualTo: numero).limit(1).get();
    if (snap.docs.isEmpty) return null;
    final d = snap.docs.first;
    return Cliente.fromMap({'id': d.id, ...d.data()});
  }

  Future<List<Cliente>> buscar(String query) async {
    // Firestore doesn't support LIKE; load all and filter locally
    final todos = await getAll();
    final q = query.toLowerCase();
    return todos.where((c) {
      return c.nombre.toLowerCase().contains(q) ||
          c.telefono.contains(q) ||
          c.numero.toString().contains(q);
    }).toList();
  }

  Future<int> _siguienteNumero() async {
    final snap = await _col.orderBy('numero', descending: true).limit(1).get();
    if (snap.docs.isEmpty) return 1;
    return (snap.docs.first.data()['numero'] as int) + 1;
  }

  Future<Cliente> create({
    required String nombre,
    required String telefono,
    String? direccion,
  }) async {
    final numero = await _siguienteNumero();
    final ref = _col.doc();
    final cliente = Cliente(
      id: ref.id,
      numero: numero,
      nombre: nombre,
      telefono: telefono,
      direccion: direccion,
    );
    final data = cliente.toMap();
    data.remove('id');
    await ref.set(data);
    return cliente;
  }

  Future<void> update(Cliente cliente) async {
    final data = cliente.toMap();
    data.remove('id');
    await _col.doc(cliente.id).update(data);
  }

  Future<void> delete(String id) async {
    await _col.doc(id).delete();
  }
}

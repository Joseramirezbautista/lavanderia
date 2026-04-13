import 'package:cloud_firestore/cloud_firestore.dart';

class AuthRepository {
  final _db = FirebaseFirestore.instance;

  Future<Map<String, dynamic>?> login(String usuario, String password) async {
    final query = await _db
        .collection('usuarios')
        .where('usuario', isEqualTo: usuario.trim())
        .where('password', isEqualTo: password)
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;
    final doc = query.docs.first;
    return {'id': doc.id, ...doc.data()};
  }
}

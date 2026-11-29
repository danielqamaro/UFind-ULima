import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreBase {
  final FirebaseFirestore db;
  final FirebaseAuth auth;
  FirestoreBase({FirebaseFirestore? db, FirebaseAuth? auth})
      : db = db ?? FirebaseFirestore.instance,
        auth = auth ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get usuarios => db.collection('usuarios');
  CollectionReference<Map<String, dynamic>> get publicaciones => db.collection('publicaciones');
  CollectionReference<Map<String, dynamic>> get solicitudes => db.collection('solicitudes');
  CollectionReference<Map<String, dynamic>> get bloqueosSolicitudes => db.collection('bloqueosSolicitudes');

  User get usuario {
    final u = auth.currentUser;
    if (u == null) throw StateError('Se requiere una sesión real de Firebase.');
    return u;
  }

  Future<String> probarConexion() async {
    // Forzar lectura del servidor, no de la caché local.
    final doc = await db.collection('pruebas_conexion').doc('estado')
        .get(const GetOptions(source: Source.server));
    if (!doc.exists) throw StateError('No existe pruebas_conexion/estado.');
    return doc.data()!['mensaje'] as String;
  }
}

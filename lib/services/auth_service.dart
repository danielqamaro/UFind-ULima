import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<UserCredential> registrar(
    String correo,
    String contrasena,
  ) async {
    return await _auth.createUserWithEmailAndPassword(
      email: correo.trim(),
      password: contrasena,
    );
  }

  Future<UserCredential> iniciarSesion(
    String correo,
    String contrasena,
  ) async {
    return await _auth.signInWithEmailAndPassword(
      email: correo.trim(),
      password: contrasena,
    );
  }

  Future<void> cerrarSesion() async {
    await _auth.signOut();
  }

  User? get usuarioActual => _auth.currentUser;

  Stream<User?> get cambiosSesion =>
      _auth.authStateChanges();
}
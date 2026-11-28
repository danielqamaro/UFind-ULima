import 'package:flutter/foundation.dart';
import 'package:ufind/models/usuario_perfil.dart';
import 'package:ufind/services/auth_service.dart';

class SessionController extends ChangeNotifier {
  // Cambiar a false para desactivar los accesos de demostración.
  static const bool habilitarDemo = true;
  static const bool demoDisponible = kDebugMode && habilitarDemo;

  AuthService? _servicio;
  AuthService get _authService => _servicio ??= AuthService();
  String? _correo;
  UsuarioPerfil? _perfil;
  String? _nombreFirebase;
  bool _esDemo = false;

  String? get correo => _correo;
  UsuarioPerfil? get perfil => _perfil;
  bool get esDemo => _esDemo;
  String get nombre => _perfil?.nombre ?? _nombreFirebase ??
      (_correo == null ? 'Estudiante' :
          _correo!.split('@').first.replaceAll(RegExp(r'[._-]+'), ' '));
  String get foto => _perfil?.foto ?? '';

  Future<void> iniciarSesion(String correo, String contrasena,
      {UsuarioPerfil? perfil}) async {
    final credencial = await _authService.iniciarSesion(
      correo.trim().toLowerCase(), contrasena,
    );
    final usuario = credencial.user!;
    _correo = usuario.email;
    _nombreFirebase = usuario.displayName;
    _perfil = perfil;
    _esDemo = false;
    notifyListeners();
  }

  Future<void> registrarCuenta(String correo, String contrasena,
      String nombre, {String carrera = ''}) async {
    final credencial = await _authService.registrar(
      correo.trim().toLowerCase(), contrasena,
    );
    final usuario = credencial.user!;
    // La cuenta ya existe aunque falle la actualización del nombre.
    try {
      await usuario.updateDisplayName(nombre.trim());
    } catch (error) {
      debugPrint('No se pudo actualizar el nombre de Firebase: $error');
    }
    _correo = usuario.email;
    _nombreFirebase = nombre.trim();
    // Perfil provisional en memoria; se migrará a Firestore.
    _perfil = UsuarioPerfil(
      id: usuario.uid,
      nombre: nombre.trim(),
      correo: usuario.email ?? correo.trim().toLowerCase(),
      carrera: carrera.trim(),
      fechaRegistro: DateTime.now(),
    );
    _esDemo = false;
    notifyListeners();
  }

  // Mantiene la firma anterior para compatibilidad con el código existente.
  // Solo debe utilizarse en pruebas de interfaz sin datos remotos.
  void ingresarDemo(String correo, {UsuarioPerfil? perfil}) {
    if (!demoDisponible) throw StateError('Modo demo desactivado.');
    if (_authService.usuarioActual != null) {
      throw StateError('Cierra la sesión real antes de entrar en modo demo.');
    }
    _correo = correo.trim().toLowerCase();
    _perfil = perfil;
    _nombreFirebase = null;
    _esDemo = true;
    notifyListeners();
  }

  Future<void> prepararDemo(String correo, {UsuarioPerfil? perfil}) async {
    if (!demoDisponible) throw StateError('Modo demo desactivado.');
    await _authService.cerrarSesion();
    ingresarDemo(correo, perfil: perfil);
  }

  void actualizarPerfil(UsuarioPerfil perfil) {
    _perfil = perfil;
    if (_esDemo) _correo = perfil.correo;
    notifyListeners();
  }

  Future<void> salir() async {
    if (!_esDemo) await _authService.cerrarSesion();
    _correo = null;
    _perfil = null;
    _nombreFirebase = null;
    _esDemo = false;
    notifyListeners();
  }
}

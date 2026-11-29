import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:ufind/models/firestore/modelos_firestore.dart';
import 'package:ufind/models/usuario_perfil.dart';
import 'package:ufind/repositories/firestore/repositorios_firestore.dart';
import 'package:ufind/services/auth_service.dart';
import 'package:ufind/services/firestore/firestore_base.dart';

enum EstadoAcceso { sinSesion, consultandoPerfil, completarPerfil, listo }

class SessionController extends ChangeNotifier {
  static const bool habilitarDemo = true;
  static const bool demoDisponible = kDebugMode && habilitarDemo;

  AuthService? _servicio;
  AuthService get _authService => _servicio ??= AuthService();
  String? _correo, _uid, _nombreFirebase, _rol;
  UsuarioPerfil? _perfil;
  bool _esDemo = false;
  String? _nombreRegistro, _carreraRegistro;
  EstadoAcceso _estado = EstadoAcceso.sinSesion;

  String? get correo => _correo;
  String? get uid => _uid;
  UsuarioPerfil? get perfil => _perfil;
  String? get rol => _rol;
  bool get esDemo => _esDemo;
  EstadoAcceso get estado => _estado;
  bool get accesoListo => _estado == EstadoAcceso.listo;
  bool get esAdministrador => accesoListo && _rol == 'administrador';
  bool get esEstudiante => accesoListo && _rol == 'estudiante';
  bool get accesoReal => accesoListo && !_esDemo;
  String get nombre => _perfil?.nombre ?? _nombreFirebase ??
      (_correo == null ? 'Estudiante' : _correo!.split('@').first.replaceAll(RegExp(r'[._-]+'), ' '));
  String get foto => _perfil?.foto ?? '';
  String get nombreSugerido => _nombreRegistro ?? _nombreFirebase ?? '';
  String get carreraSugerida => _carreraRegistro ?? '';
  bool get tieneRegistroPendiente => _nombreRegistro != null;

  bool _institucional(String correo) => RegExp(r'^[^@]+@aloe[.]ulima[.]edu[.]pe$').hasMatch(correo);

  void _limpiar() {
    _correo = null;
    _uid = null;
    _perfil = null;
    _nombreFirebase = null;
    _rol = null;
    _esDemo = false;
    _nombreRegistro = null;
    _carreraRegistro = null;
    _estado = EstadoAcceso.sinSesion;
  }

  void _adoptar(User usuario) {
    _uid = usuario.uid;
    _correo = usuario.email;
    _nombreFirebase = usuario.displayName;
    _esDemo = false;
    _perfil = null;
    _rol = null;
    _estado = EstadoAcceso.consultandoPerfil;
  }

  Future<void> iniciarSesion(String correo, String contrasena, {UsuarioPerfil? perfil}) async {
    final email = correo.trim().toLowerCase();
    if (!_institucional(email)) throw ArgumentError('Correo institucional requerido.');
    final credencial = await _authService.iniciarSesion(email, contrasena);
    _limpiar();
    _adoptar(credencial.user!);
    // El perfil local no es una fuente de identidad ni de permisos reales.
    notifyListeners();
  }

  Future<void> registrarCuenta(String correo, String contrasena, String nombre, {String carrera = ''}) async {
    final email = correo.trim().toLowerCase();
    final n = nombre.trim();
    final c = carrera.trim();
    if (!_institucional(email) || n.length < 3 || n.length > 150 || c.length > 150) {
      throw ArgumentError('Datos de registro inválidos.');
    }
    final credencial = await _authService.registrar(email, contrasena);
    final usuario = credencial.user!;
    _limpiar();
    _adoptar(usuario);
    _nombreRegistro = n;
    _carreraRegistro = c;
    _nombreFirebase = n;
    try {
      await usuario.updateDisplayName(n);
    } catch (error) {
      debugPrint('No se pudo actualizar el nombre de Firebase: $error');
    }
    notifyListeners();
  }

  // Solo se llama desde la pantalla inicial de sesión, después de inicializar Firebase.
  Future<bool> restaurarSesion() async {
    if (_esDemo) return true;
    final usuario = await _authService.cambiosSesion.first;
    _limpiar();
    if (usuario != null) _adoptar(usuario);
    notifyListeners();
    return usuario != null;
  }

  // Consulta el perfil y el rol desde el servidor, nunca desde la caché local.
  Future<EstadoAcceso> comprobarAcceso() async {
    if (_esDemo) return _estado;
    final actual = _authService.usuarioActual;
    if (actual == null) {
      _limpiar();
      notifyListeners();
      return _estado;
    }
    if (_uid != actual.uid) {
      _limpiar();
      _adoptar(actual);
    }
    final uidEsperado = actual.uid;
    _perfil = null;
    _rol = null;
    _estado = EstadoAcceso.consultandoPerfil;
    notifyListeners();
    final base = FirestoreBase();
    await actual.reload();
    final usuario = base.usuario;
    if (usuario.uid != uidEsperado || _uid != uidEsperado) throw StateError('La sesión cambió.');
    _correo = usuario.email;
    _nombreFirebase = usuario.displayName ?? _nombreRegistro;
    if (!_institucional(_correo ?? '')) {
      throw StateError('Se requiere un correo institucional.');
    }
    final doc = await base.usuarios.doc(uidEsperado).get(const GetOptions(source: Source.server));
    if (_authService.usuarioActual?.uid != uidEsperado || _uid != uidEsperado) {
      throw StateError('La sesión cambió.');
    }
    if (!doc.exists) {
      _estado = EstadoAcceso.completarPerfil;
      notifyListeners();
      return _estado;
    }
    final remoto = PerfilFirestore.desdeDocumento(doc);
    if (remoto.rol != 'estudiante' && remoto.rol != 'administrador') {
      throw StateError('El perfil no tiene un rol válido.');
    }
    if (remoto.correo != _correo) throw StateError('El correo del perfil no coincide con la cuenta.');
    _perfil = UsuarioPerfil(id: remoto.id, nombre: remoto.nombre, correo: remoto.correo,
      carrera: remoto.carrera, telefono: remoto.telefono, foto: remoto.foto,
      fechaRegistro: remoto.fechaRegistro ?? DateTime.now());
    _rol = remoto.rol;
    _nombreRegistro = null;
    _carreraRegistro = null;
    _estado = EstadoAcceso.listo;
    notifyListeners();
    return _estado;
  }

  Future<EstadoAcceso> completarPerfil(String nombre, String carrera) async {
    if (_esDemo || _estado != EstadoAcceso.completarPerfil || _uid == null ||
        _authService.usuarioActual?.uid != _uid) throw StateError('Inicia sesión y completa tu perfil primero.');
    final n = nombre.trim();
    final c = carrera.trim();
    if (n.length < 3 || n.length > 150 || c.length > 150) throw ArgumentError('Datos inválidos.');
    // El repositorio asigna estudiante y las reglas impiden elevar ese rol.
    await FirebasePerfilesRepository(FirestoreBase()).crearPropio(nombre: n, carrera: c);
    return comprobarAcceso();
  }

  void ingresarDemo(String correo, {UsuarioPerfil? perfil, bool administrador = false}) {
    if (!demoDisponible) throw StateError('Modo demo desactivado.');
    // Firebase puede no estar inicializado en las pruebas unitarias de los módulos locales.
    if (Firebase.apps.isNotEmpty && _authService.usuarioActual != null) {
      throw StateError('Cierra la sesión real antes de entrar en modo demo.');
    }
    _limpiar();
    _correo = correo.trim().toLowerCase();
    _perfil = perfil;
    _esDemo = true;
    _rol = administrador ? 'administrador' : 'estudiante';
    _estado = EstadoAcceso.listo;
    notifyListeners();
  }

  Future<void> prepararDemo(String correo, {UsuarioPerfil? perfil, bool administrador = false}) async {
    if (!demoDisponible) throw StateError('Modo demo desactivado.');
    if (Firebase.apps.isNotEmpty) await _authService.cerrarSesion();
    ingresarDemo(correo, perfil: perfil, administrador: administrador);
  }

  // Compatibilidad con las pantallas locales. No permite cambiar el correo, UID ni rol real.
  void actualizarPerfil(UsuarioPerfil perfil) {
    if (!_esDemo) return;
    _perfil = perfil;
    _correo = perfil.correo;
    notifyListeners();
  }

  Future<void> salir() async {
    if (!_esDemo && Firebase.apps.isNotEmpty) await _authService.cerrarSesion();
    _limpiar();
    notifyListeners();
  }

  // Solo refresca los datos visibles tras guardar; no adopta correo, UID ni rol.
  void actualizarDatosPerfilRemoto(UsuarioPerfil perfil) {
    if (!accesoReal || _perfil == null || perfil.id != _uid ||
        perfil.correo != _correo) {
      return;
    }
    _perfil = _perfil!.copyWith(nombre: perfil.nombre, carrera: perfil.carrera,
      telefono: perfil.telefono, foto: perfil.foto);
    notifyListeners();
  }
}

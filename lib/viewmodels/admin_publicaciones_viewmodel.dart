import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:ufind/models/firestore/modelos_firestore.dart';
import 'package:ufind/repositories/firestore/contratos_firestore.dart';

/// Publicaciones del panel admin conectadas a Firestore (sesión real).
/// El modo demo sigue usando PublicacionesViewModel con datos locales.
class AdminPublicacionesViewModel extends ChangeNotifier {
  AdminPublicacionesViewModel(this._repositorio);

  final PublicacionesRemotas _repositorio;
  StreamSubscription<List<PublicacionFirestore>>? _suscripcion;

  List<PublicacionFirestore> _publicaciones = const [];
  bool _cargando = false;
  String? _error;

  List<PublicacionFirestore> get publicaciones => _publicaciones;
  bool get cargando => _cargando;
  String? get error => _error;

  int get cantidadPublicaciones => _publicaciones.length;
  int get cantidadDisponibles => _contar('Disponible');
  int get cantidadReclamados => _contar('Reclamado');
  int get cantidadEntregados => _contar('Entregado');

  int _contar(String estado) =>
      _publicaciones.where((p) => p.estado == estado).length;

  /// Empieza a escuchar la colección en tiempo real.
  void iniciar() {
    if (_suscripcion != null) return;
    _cargando = true;
    _error = null;
    notifyListeners();
    _suscripcion = _repositorio.observar().listen(
      (lista) {
        _publicaciones = _ordenar(lista);
        _cargando = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object e) {
        _cargando = false;
        _error = mensajeError(e);
        notifyListeners();
      },
    );
  }

  /// Vuelve a conectarse después de un error.
  void reintentar() {
    _suscripcion?.cancel();
    _suscripcion = null;
    iniciar();
  }

  List<PublicacionFirestore> _ordenar(List<PublicacionFirestore> lista) {
    final copia = [...lista];
    // Más recientes primero. Una escritura pendiente aún no tiene fechaRegistro.
    copia.sort((a, b) {
      final fa = a.fechaRegistro;
      final fb = b.fechaRegistro;
      if (fa == null && fb == null) return 0;
      if (fa == null) return -1;
      if (fb == null) return 1;
      return fb.compareTo(fa);
    });
    return copia;
  }

  List<PublicacionFirestore> filtrar({
    required String busqueda,
    required String estado,
  }) {
    final texto = busqueda.trim().toLowerCase();
    return _publicaciones.where((p) {
      final coincideTexto = p.nombre.toLowerCase().contains(texto) ||
          p.edificio.toLowerCase().contains(texto);
      final coincideEstado = estado == 'Todos' || p.estado == estado;
      return coincideTexto && coincideEstado;
    }).toList();
  }

  Future<String> crear(PublicacionFirestore publicacion) =>
      _repositorio.crear(publicacion);

  Future<void> actualizar(PublicacionFirestore publicacion) =>
      _repositorio.actualizar(publicacion);

  Future<void> eliminar(String id) => _repositorio.eliminar(id);

  Future<void> cambiarEstado(PublicacionFirestore p, String nuevoEstado) =>
      _repositorio.actualizar(PublicacionFirestore(
        id: p.id,
        nombre: p.nombre,
        categoria: p.categoria,
        descripcion: p.descripcion,
        fecha: p.fecha,
        ubicacion: p.ubicacion,
        estado: nuevoEstado,
        tipo: p.tipo,
        usuario: p.usuario,
        contacto: p.contacto,
        edificio: p.edificio,
        piso: p.piso,
        referencia: p.referencia,
        fotografia: p.fotografia,
        latitud: p.latitud,
        longitud: p.longitud,
        usuarioId: p.usuarioId,
        fechaRegistro: p.fechaRegistro,
      ));

  /// Traduce errores de Firebase a mensajes para el usuario.
  static String mensajeError(Object e) {
    if (e is ArgumentError) return '${e.message}';
    if (e is FirebaseException) {
      switch (e.code) {
        case 'permission-denied':
          return 'No tienes permisos de administrador para esta acción.';
        case 'unavailable':
          return 'Sin conexión con el servidor. Inténtalo de nuevo.';
        case 'not-found':
          return 'La publicación ya no existe.';
      }
    }
    return 'Ocurrió un error inesperado. Inténtalo de nuevo.';
  }

  @override
  void dispose() {
    _suscripcion?.cancel();
    super.dispose();
  }
}

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ufind/models/firestore/modelos_firestore.dart';
import 'package:ufind/models/publicacion_mapa.dart';
import 'package:ufind/repositories/firestore/contratos_firestore.dart';

import 'publicaciones_viewmodel.dart';
import 'session_controller.dart';

class MapaViewModel extends ChangeNotifier {
  final PublicacionesViewModel locales;
  final SessionController sesion;
  final PublicacionesRemotas Function() crearRepositorio;
  StreamSubscription<List<PublicacionFirestore>>? _suscripcion;
  int _version = 0;
  List<PublicacionMapa> publicaciones = [];
  bool cargando = false;
  String? error;

  MapaViewModel({
    required this.locales,
    required this.sesion,
    required this.crearRepositorio,
  }) {
    locales.addListener(_actualizarLocales);
    sesion.addListener(recargar);
    recargar();
  }

  void _actualizarLocales() {
    if (!sesion.esDemo) return;
    publicaciones = locales
        .obtenerPublicaciones()
        .map(PublicacionMapa.local)
        .toList();
    notifyListeners();
  }

  void recargar() {
    final version = ++_version;
    _suscripcion?.cancel();
    _suscripcion = null;
    publicaciones = [];
    error = null;
    cargando = false;
    if (sesion.esDemo) {
      _actualizarLocales();
      return;
    }
    if (!sesion.accesoReal) {
      error = 'Inicia sesión para consultar las publicaciones.';
      notifyListeners();
      return;
    }
    cargando = true;
    notifyListeners();
    try {
      _suscripcion = crearRepositorio().observar().listen(
        (datos) {
          if (version != _version) return;
          publicaciones = datos.map(PublicacionMapa.remota).toList();
          cargando = false;
          error = null;
          notifyListeners();
        },
        onError: (Object e) {
          if (version != _version) return;
          _mostrarError();
        },
      );
    } catch (_) {
      _mostrarError();
    }
  }

  void _mostrarError() {
    publicaciones = [];
    cargando = false;
    error = 'No se pudieron cargar las publicaciones. Intenta nuevamente.';
    notifyListeners();
  }

  List<PublicacionMapa> enUbicacion(String id, String estado) => publicaciones
      .where(
        (p) =>
            p.ubicacionCampus?.id == id &&
            (estado == 'Todos' || p.estado == estado),
      )
      .toList();

  int get sinUbicacion =>
      publicaciones.where((p) => p.ubicacionCampus?.verificada != true).length;

  @override
  void dispose() {
    ++_version;
    _suscripcion?.cancel();
    locales.removeListener(_actualizarLocales);
    sesion.removeListener(recargar);
    super.dispose();
  }
}

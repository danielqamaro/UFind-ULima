import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ufind/models/usuario_perfil.dart';
import 'package:ufind/models/firestore/modelos_firestore.dart';
import 'package:ufind/repositories/firestore/contratos_firestore.dart';

import 'session_controller.dart';
import 'usuarios_viewmodel.dart';

import 'package:ufind/services/fotos_remotas_service.dart';

/// Edición del titular. No crea perfiles ni cambia identidad o permisos.
class PerfilViewModel extends ChangeNotifier {
  final SessionController sesion;
  final UsuariosViewModel locales;
  final PerfilesRemotos Function() crearRepositorio;
  final String? _uid;
  final String? _correo;
  final bool esDemo;
  StreamSubscription<PerfilFirestore?>? _suscripcion;
  UsuarioPerfil? perfil;
  bool cargando = true;
  bool guardando = false;
  String? error;
  bool _cerrado = false;
  bool _sesionCambio = false;
  int _version = 0;

  PerfilViewModel({
    required this.sesion,
    required this.locales,
    required this.crearRepositorio,
  }) : _uid = sesion.uid,
       _correo = sesion.correo,
       esDemo = sesion.esDemo {
    sesion.addListener(_comprobarSesion);
    cargar();
  }

  bool get sesionVigente =>
      !_cerrado &&
      !_sesionCambio &&
      sesion.esDemo == esDemo &&
      sesion.correo == _correo &&
      (esDemo ? sesion.accesoListo : sesion.accesoReal && sesion.uid == _uid);

  void _comprobarSesion() {
    if (sesionVigente) return;
    _sesionCambio = true;
    ++_version;
    _suscripcion?.cancel();
    perfil = null;
    cargando = false;
    error = 'La sesión cambió. Vuelve a abrir tu perfil.';
    notifyListeners();
  }

  void cargar() {
    if (!sesionVigente) return;
    final version = ++_version;
    _suscripcion?.cancel();
    error = null;
    perfil = null;
    cargando = !esDemo;
    if (esDemo) {
      perfil =
          sesion.perfil ??
          UsuarioPerfil(
            id: '',
            nombre: sesion.nombre,
            correo: _correo!,
            fechaRegistro: DateTime.now(),
          );
    } else {
      try {
        _suscripcion = crearRepositorio().observarPropio().listen(
          (remoto) {
            if (version != _version || !sesionVigente) return;
            cargando = false;
            if (remoto == null ||
                remoto.id != _uid ||
                remoto.correo != _correo) {
              perfil = null;
              error = 'No se encontró un perfil válido para esta sesión.';
            } else {
              perfil = UsuarioPerfil(
                id: remoto.id,
                nombre: remoto.nombre,
                correo: remoto.correo,
                carrera: remoto.carrera,
                telefono: remoto.telefono,
                foto: remoto.foto,
                fechaRegistro: remoto.fechaRegistro ?? DateTime.now(),
              );
              error = null;
            }
            notifyListeners();
          },
          onError: (Object _) {
            if (version != _version || !sesionVigente) return;
            cargando = false;
            perfil = null;
            error = 'No se pudo cargar el perfil. Intenta nuevamente.';
            notifyListeners();
          },
        );
      } catch (_) {
        cargando = false;
        error = 'No se pudo cargar el perfil. Intenta nuevamente.';
      }
    }
    notifyListeners();
  }

  Future<bool> guardar({
    required String nombre,
    required String carrera,
    required String telefono,
    required String foto,
  }) async {
    if (guardando || cargando || perfil == null || !sesionVigente) return false;
    final n = nombre.trim(), c = carrera.trim(), t = telefono.trim();
    if (n.length < 3 ||
        n.length > 150 ||
        c.length > 150 ||
        (t.isNotEmpty && !RegExp(r'^\+?[0-9 ]{7,15}$').hasMatch(t))) {
      error = 'Revisa el nombre, la carrera y el teléfono.';
      notifyListeners();
      return false;
    }
    final anterior = perfil!;
    final fotoGuardada = esDemo || foto.startsWith('file:')
        ? foto
        : _referenciaRemota(foto);
    guardando = true;
    error = null;
    notifyListeners();
    try {
      UsuarioPerfil actualizado;
      if (esDemo) {
        actualizado = await locales.actualizar(
          correoAnterior: _correo!,
          nombre: n,
          correo: _correo,
          carrera: c,
          telefono: t,
          foto: fotoGuardada,
        );
      } else {
        await crearRepositorio().actualizarPropio(
          nombre: n,
          carrera: c,
          telefono: t,
          foto: fotoGuardada,
        );
        actualizado = anterior.copyWith(
          nombre: n,
          carrera: c,
          telefono: t,
          foto: fotoGuardada.startsWith('file:')
              ? FotosRemotasService.referencia('fotos_perfiles', _uid!)
              : fotoGuardada,
        );
      }
      if (!sesionVigente) return false;
      perfil = actualizado;
      if (esDemo) {
        sesion.actualizarPerfil(actualizado);
      } else {
        sesion.actualizarDatosPerfilRemoto(actualizado);
      }
      return true;
    } catch (_) {
      if (sesionVigente) {
        error = 'No se pudieron guardar los cambios. Intenta nuevamente.';
      }
      return false;
    } finally {
      guardando = false;
      if (!_cerrado) notifyListeners();
    }
  }

  String _referenciaRemota(String foto) {
    if (FotosRemotasService.esReferencia(foto)) return foto;
    final uri = Uri.tryParse(foto);
    return foto.length <= 2048 &&
            uri != null &&
            uri.host.isNotEmpty &&
            (uri.scheme == 'https' || uri.scheme == 'gs')
        ? foto
        : '';
  }

  @override
  void dispose() {
    _cerrado = true;
    ++_version;
    _suscripcion?.cancel();
    sesion.removeListener(_comprobarSesion);
    super.dispose();
  }
}

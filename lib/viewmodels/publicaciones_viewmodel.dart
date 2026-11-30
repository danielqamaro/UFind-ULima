
import 'dart:async';

import 'package:flutter/material.dart';

import 'package:ufind/demo/publicaciones_demo.dart';
import 'package:ufind/models/objeto_publicacion.dart';
import 'package:ufind/models/firestore/modelos_firestore.dart';
import 'package:ufind/repositories/publicaciones_repository.dart';
import 'package:ufind/repositories/firestore/contratos_firestore.dart';

class PublicacionesViewModel extends ChangeNotifier {
  static const String contactoAdministracion =
      'objetosperdidos@ulima.edu.pe';

  final PublicacionesRepository? repository;

  PublicacionesRemotas? _remoto;
  StreamSubscription<List<PublicacionFirestore>>? _suscripcionRemota;

  bool _firebaseActivo = false;

  PublicacionesViewModel({
    this.repository,
  });

  int _siguienteId = 8;

  final List<ObjetoPublicacion> _publicaciones =
  crearPublicacionesDemo(
    contactoAdministracion: contactoAdministracion,
  );

  final Map<String, int> _idsLocalesPorFirestore = {};

  Future<void> cargar() async {
    if (repository == null) return;

    try {
      final guardadas = await repository!.cargar();

      if (guardadas == null) return;

      _publicaciones
        ..clear()
        ..addAll(guardadas);

      for (final item in _publicaciones) {
        if (item.id >= _siguienteId) {
          _siguienteId = item.id + 1;
        }
      }

      notifyListeners();
    } catch (error) {
      debugPrint('No fue posible cargar publicaciones: $error');
    }
  }

  void conectarRemoto(PublicacionesRemotas remoto) {
    if (_firebaseActivo) return;

    _firebaseActivo = true;
    _remoto = remoto;

    _suscripcionRemota = remoto.observar().listen(
          (publicacionesRemotas) {
        final nuevas = <ObjetoPublicacion>[];

        for (final p in publicacionesRemotas) {
          final idLocal = _idsLocalesPorFirestore.putIfAbsent(
            p.id,
                () => _siguienteId++,
          );

          nuevas.add(
            ObjetoPublicacion(
              id: idLocal,
              firestoreId: p.id,
              nombre: p.nombre,
              categoria: p.categoria,
              descripcion: p.descripcion,
              fecha: _formatearFecha(p.fecha),
              ubicacion: p.ubicacion,
              estado: p.estado,
              tipo: p.tipo,
              usuario: p.usuario,
              contacto: p.contacto,
              edificio: p.edificio,
              piso: p.piso,
              referencia: p.referencia,
              fotografia: p.fotografia,
              latitud: p.latitud,
              longitud: p.longitud,
            ),
          );
        }

        _publicaciones
          ..clear()
          ..addAll(nuevas);

        notifyListeners();
      },
      onError: (error) {
        debugPrint('Error observando publicaciones de Firebase: $error');
      },
    );
  }

  String _formatearFecha(DateTime fecha) {
    final dia = fecha.day.toString().padLeft(2, '0');
    final mes = fecha.month.toString().padLeft(2, '0');
    return '$dia/$mes/${fecha.year}';
  }

  DateTime _convertirFecha(String valor) {
    final partes = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$')
        .firstMatch(valor.trim());

    if (partes == null) {
      return DateTime.now();
    }

    final dia = int.parse(partes[1]!);
    final mes = int.parse(partes[2]!);
    final anio = int.parse(partes[3]!);

    return DateTime(anio, mes, dia);
  }

  String _fotografiaRemota(String fotografia) {
    final valor = fotografia.trim();

    if (valor.startsWith('https://') ||
        valor.startsWith('http://') ||
        valor.startsWith('gs://') ||
        valor.startsWith('firestore://') ||
        valor.startsWith('file:')) {
      return valor;
    }

    return '';
  }

  PublicacionFirestore _convertirAFirestore(
      ObjetoPublicacion objeto,
      ) {
    return PublicacionFirestore(
      id: objeto.firestoreId ?? '',
      nombre: objeto.nombre,
      categoria: objeto.categoria,
      descripcion: objeto.descripcion,
      fecha: _convertirFecha(objeto.fecha),
      ubicacion: objeto.ubicacion,
      estado: objeto.estado,
      tipo: objeto.tipo,
      usuario: objeto.usuario,
      contacto: objeto.contacto,
      edificio: objeto.edificio,
      piso: objeto.piso,
      referencia: objeto.referencia,
      fotografia: _fotografiaRemota(objeto.fotografia),
      latitud: objeto.latitud,
      longitud: objeto.longitud,
    );
  }

  void _persistirLocalmente() {
    final repo = repository;
    if (repo == null) return;

    unawaited(
      repo.guardar(_publicaciones).catchError((Object error) {
        debugPrint('Error guardando publicaciones localmente: $error');
      }),
    );
  }

  Future<void> _crearRemoto(ObjetoPublicacion objeto) async {
    final remoto = _remoto;
    if (remoto == null) return;

    try {
      final id = await remoto.crear(_convertirAFirestore(objeto));

      objeto.firestoreId = id;
      _idsLocalesPorFirestore[id] = objeto.id;
    } catch (error) {
      debugPrint('Error creando publicación en Firebase: $error');

      _publicaciones.removeWhere((p) => p.id == objeto.id);
      notifyListeners();
    }
  }

  Future<void> _actualizarRemoto(ObjetoPublicacion objeto) async {
    final remoto = _remoto;
    final firestoreId = objeto.firestoreId;

    if (remoto == null || firestoreId == null) return;

    try {
      await remoto.actualizar(_convertirAFirestore(objeto));
    } catch (error) {
      debugPrint('Error actualizando publicación en Firebase: $error');
    }
  }

  List<ObjetoPublicacion> obtenerPublicaciones() {
    return _publicaciones.toList();
  }

  List<ObjetoPublicacion> obtenerRecientes() {
    return _publicaciones.take(3).toList();
  }

  List<ObjetoPublicacion> filtrarPublicaciones({
    required String busqueda,
    required String categoria,
    DateTime? fechaDesde,
    DateTime? fechaHasta,
  }) {
    final texto = busqueda.trim().toLowerCase();
    final desde = fechaDesde == null
        ? null
        : DateUtils.dateOnly(fechaDesde);
    final hasta = fechaHasta == null
        ? null
        : DateUtils.dateOnly(fechaHasta);

    return _publicaciones.where((objeto) {
      final coincideNombre =
      objeto.nombre.toLowerCase().contains(texto);

      final coincideCategoria =
          categoria == 'Todas' || objeto.categoria == categoria;

      if (!coincideNombre || !coincideCategoria) {
        return false;
      }

      if (desde == null && hasta == null) {
        return true;
      }

      final fecha = _leerFecha(objeto.fecha);

      return fecha != null &&
          (desde == null || !fecha.isBefore(desde)) &&
          (hasta == null || !fecha.isAfter(hasta));
    }).toList();
  }

  DateTime? _leerFecha(String valor) {
    final partes = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$')
        .firstMatch(valor.trim());

    if (partes == null) return null;

    final dia = int.parse(partes[1]!);
    final mes = int.parse(partes[2]!);
    final anio = int.parse(partes[3]!);

    final fecha = DateTime(anio, mes, dia);

    return fecha.year == anio &&
        fecha.month == mes &&
        fecha.day == dia
        ? fecha
        : null;
  }

  List<ObjetoPublicacion> filtrarAdministracion({
    required String busqueda,
    required String estado,
  }) {
    final texto = busqueda.trim().toLowerCase();

    return _publicaciones.where((objeto) {
      final coincideTexto =
          objeto.nombre.toLowerCase().contains(texto) ||
              objeto.edificio.toLowerCase().contains(texto);

      final coincideEstado =
          estado == 'Todos' || objeto.estado == estado;

      return coincideTexto && coincideEstado;
    }).toList();
  }

  void agregarPublicacion({
    required String nombre,
    required String categoria,
    required String descripcion,
    required String fecha,
    required String edificio,
    required String piso,
    required String referencia,
    required String fotografia,
    required double latitud,
    required double longitud,
  }) {
    final objeto = ObjetoPublicacion(
      id: _siguienteId++,
      nombre: nombre,
      categoria: categoria,
      descripcion: descripcion,
      fecha: fecha,
      ubicacion: '$edificio, $piso',
      estado: 'Disponible',
      tipo: 'Encontrado',
      usuario: 'Administración ULima',
      contacto: contactoAdministracion,
      edificio: edificio,
      piso: piso,
      referencia: referencia,
      fotografia: fotografia,
      latitud: latitud,
      longitud: longitud,
    );

    _publicaciones.insert(0, objeto);
    notifyListeners();

    if (_remoto != null) {
      unawaited(_crearRemoto(objeto));
    } else {
      _persistirLocalmente();
    }
  }

  void actualizarPublicacion({
    required ObjetoPublicacion objeto,
    required String nombre,
    required String categoria,
    required String descripcion,
    required String fecha,
    required String edificio,
    required String piso,
    required String referencia,
    required String fotografia,
    required double latitud,
    required double longitud,
  }) {
    objeto.nombre = nombre;
    objeto.categoria = categoria;
    objeto.descripcion = descripcion;
    objeto.fecha = fecha;
    objeto.edificio = edificio;
    objeto.piso = piso;
    objeto.referencia = referencia;
    objeto.ubicacion = '$edificio, $piso';
    objeto.fotografia = fotografia;
    objeto.latitud = latitud;
    objeto.longitud = longitud;

    notifyListeners();

    if (_remoto != null) {
      unawaited(_actualizarRemoto(objeto));
    } else {
      _persistirLocalmente();
    }
  }

  void eliminarPublicacion(int id) {
    final indice = _publicaciones.indexWhere(
          (objeto) => objeto.id == id,
    );

    if (indice == -1) return;

    final objeto = _publicaciones[indice];

    _publicaciones.removeAt(indice);
    notifyListeners();

    final remoto = _remoto;
    final firestoreId = objeto.firestoreId;

    if (remoto != null && firestoreId != null) {
      unawaited(
        remoto.eliminar(firestoreId).catchError((Object error) {
          debugPrint('Error eliminando publicación de Firebase: $error');
        }),
      );
    } else if (remoto == null) {
      _persistirLocalmente();
    }
  }

  void cambiarEstado(int id, String nuevoEstado) {
    for (final objeto in _publicaciones) {
      if (objeto.id == id) {
        objeto.estado = nuevoEstado;
        notifyListeners();

        if (_remoto != null) {
          unawaited(_actualizarRemoto(objeto));
        } else {
          _persistirLocalmente();
        }

        return;
      }
    }
  }

  int get cantidadPublicaciones => _publicaciones.length;

  int get cantidadDisponibles =>
      _publicaciones.where((p) => p.estado == 'Disponible').length;

  int get cantidadReclamados =>
      _publicaciones.where((p) => p.estado == 'Reclamado').length;

  int get cantidadEntregados =>
      _publicaciones.where((p) => p.estado == 'Entregado').length;

  @override
  void dispose() {
    _suscripcionRemota?.cancel();
    super.dispose();
  }
}

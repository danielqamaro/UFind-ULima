import 'dart:async';

import 'package:ufind/models/firestore/modelos_firestore.dart';
import 'package:ufind/models/objeto_publicacion.dart';
import 'package:ufind/repositories/firestore/contratos_firestore.dart';
import 'package:ufind/viewmodels/publicaciones_viewmodel.dart';

/// Adapta las publicaciones locales (modo demo) al contrato de Firestore
/// para que las pantallas admin funcionen igual en demo y en sesión real.
/// No escribe nada en Firestore.
class DemoPublicacionesAdminRepository implements PublicacionesRemotas {
  DemoPublicacionesAdminRepository(this._local);

  final PublicacionesViewModel _local;

  @override
  Stream<List<PublicacionFirestore>> observar() {
    late final StreamController<List<PublicacionFirestore>> controlador;
    void emitir() => controlador.add(_convertirTodas());
    controlador = StreamController<List<PublicacionFirestore>>(
      onListen: () {
        emitir();
        _local.addListener(emitir);
      },
      onCancel: () => _local.removeListener(emitir),
    );
    return controlador.stream;
  }

  @override
  Future<String> crear(PublicacionFirestore p) async {
    _local.agregarPublicacion(
      nombre: p.nombre,
      categoria: p.categoria,
      descripcion: p.descripcion,
      fecha: _formatear(p.fecha),
      edificio: p.edificio,
      piso: p.piso,
      referencia: p.referencia,
      fotografia: p.fotografia,
      latitud: p.latitud,
      longitud: p.longitud,
    );
    return '${_local.obtenerPublicaciones().first.id}';
  }

  @override
  Future<void> actualizar(PublicacionFirestore p) async {
    final objeto = _buscar(p.id);
    _local.actualizarPublicacion(
      objeto: objeto,
      nombre: p.nombre,
      categoria: p.categoria,
      descripcion: p.descripcion,
      fecha: _formatear(p.fecha),
      edificio: p.edificio,
      piso: p.piso,
      referencia: p.referencia,
      fotografia: p.fotografia,
      latitud: p.latitud,
      longitud: p.longitud,
    );
    if (objeto.estado != p.estado) {
      _local.cambiarEstado(objeto.id, p.estado);
    }
  }

  @override
  Future<void> eliminar(String id) async {
    _local.eliminarPublicacion(_buscar(id).id);
  }

  ObjetoPublicacion _buscar(String id) {
    final numero = int.tryParse(id);
    return _local.obtenerPublicaciones().firstWhere(
          (o) => o.id == numero,
          orElse: () => throw StateError('La publicación ya no existe.'),
        );
  }

  List<PublicacionFirestore> _convertirTodas() {
    final lista = _local.obtenerPublicaciones();
    return [
      for (var i = 0; i < lista.length; i++)
        _convertir(lista[i], lista.length - i),
    ];
  }

  // `orden` conserva el orden local (más reciente primero) al ordenar.
  PublicacionFirestore _convertir(ObjetoPublicacion o, int orden) =>
      PublicacionFirestore(
        id: '${o.id}',
        nombre: o.nombre,
        categoria: o.categoria,
        descripcion: o.descripcion,
        fecha: _leerFecha(o.fecha),
        ubicacion: o.ubicacion,
        estado: o.estado,
        tipo: o.tipo,
        usuario: o.usuario,
        contacto: o.contacto,
        edificio: o.edificio,
        piso: o.piso,
        referencia: o.referencia,
        fotografia: o.fotografia,
        latitud: o.latitud,
        longitud: o.longitud,
        fechaRegistro: DateTime.fromMillisecondsSinceEpoch(orden),
      );

  DateTime _leerFecha(String texto) {
    final partes = texto.trim().split('/');
    if (partes.length == 3) {
      final dia = int.tryParse(partes[0]);
      final mes = int.tryParse(partes[1]);
      final anio = int.tryParse(partes[2]);
      if (dia != null && mes != null && anio != null) {
        return DateTime(anio, mes, dia);
      }
    }
    return DateTime.now();
  }

  String _formatear(DateTime f) =>
      '${f.day.toString().padLeft(2, '0')}/'
      '${f.month.toString().padLeft(2, '0')}/${f.year}';
}
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ufind/models/firestore/modelos_firestore.dart';
import 'package:ufind/models/ubicacion_campus.dart';
import 'package:ufind/repositories/firestore/contratos_firestore.dart';
import 'package:ufind/viewmodels/mapa_viewmodel.dart';
import 'package:ufind/viewmodels/publicaciones_viewmodel.dart';
import 'package:ufind/viewmodels/session_controller.dart';

class SesionMapaPrueba extends SessionController {
  bool demo = false;
  bool real = true;
  @override
  bool get esDemo => demo;
  @override
  bool get accesoReal => real;
  void cerrar() {
    real = false;
    notifyListeners();
  }
}

class RepositorioMapaPrueba implements PublicacionesRemotas {
  final eventos = StreamController<List<PublicacionFirestore>>.broadcast();
  @override
  Stream<List<PublicacionFirestore>> observar() => eventos.stream;
  @override
  Future<String> crear(PublicacionFirestore p) => throw UnimplementedError();
  @override
  Future<void> actualizar(PublicacionFirestore p) => throw UnimplementedError();
  @override
  Future<void> eliminar(String id) => throw UnimplementedError();
}

PublicacionFirestore publicacion(
  String id,
  String edificio, {
  String estado = 'Disponible',
}) => PublicacionFirestore(
  id: id,
  nombre: 'Objeto de prueba',
  categoria: 'Otros',
  descripcion: '',
  fecha: DateTime(2026, 11, 29),
  ubicacion: edificio,
  edificio: edificio,
  estado: estado,
  tipo: 'Encontrado',
  latitud: 0,
  longitud: 0,
);

void main() {
  test('Solo asocia nombres y alias completos verificados', () {
    expect(buscarUbicacion('  edificio  a1 ')?.id, 'A1');
    expect(buscarUbicacion('Pabellon V')?.id, 'A1');
    expect(buscarUbicacion('Biblioteca')?.id, 'BIBLIOTECA');
    expect(buscarUbicacion('A10'), isNull);
    expect(buscarUbicacion('O2')?.verificada, isTrue);
    expect(buscarUbicacion('Torre A')?.id, 'O1');
    expect(buscarUbicacion('Torre B')?.id, 'O2');
    expect(buscarUbicacion('Pabellón R')?.id, 'N');
    expect(buscarUbicacion(''), isNull);
  });

  test(
    'Catálogo único, búsqueda normalizada y correspondencia conservadora',
    () {
      expect(
        ubicacionesCampus.map((u) => u.id).toSet().length,
        ubicacionesCampus.length,
      );
      expect(
        obtenerUbicacionesVerificadas().every(
          (u) => u.latitud != null && u.longitud != null,
        ),
        isTrue,
      );
      expect(
        buscarUbicaciones('  CAFETERIA ').map((u) => u.id),
        containsAll(['F2', 'CAFETERIA_O', 'CAFETERIA_PRINCIPAL']),
      );
      expect(buscarUbicaciones('o2').single.verificada, isTrue);
      expect(buscarUbicaciones('inexistente'), isEmpty);
      expect(buscarUbicaciones(''), isEmpty);
      expect(
        buscarUbicacion('Cafe\u0301tería principal')?.id,
        'CAFETERIA_PRINCIPAL',
      );
      expect(buscarUbicacionPorId('a1')?.id, 'A1');
      expect(
        relacionarUbicacion(edificio: '', ubicacion: ' biblioteca ')?.id,
        'BIBLIOTECA',
      );
      expect(relacionarUbicacion(edificio: 'A1', ubicacion: 'G'), isNull);
      expect(
        relacionarUbicacion(edificio: 'D1', ubicacion: 'aula 101')?.verificada,
        isFalse,
      );
      expect(
        relacionarUbicacion(edificio: '', ubicacion: 'Cerca de A1'),
        isNull,
      );
    },
  );

  test(
    'Demo conserva IDs int, filtro y cambios locales sin crear Firebase',
    () {
      final locales = PublicacionesViewModel();
      final sesion = SesionMapaPrueba()..demo = true;
      final modelo = MapaViewModel(
        locales: locales,
        sesion: sesion,
        crearRepositorio: () => throw StateError('Demo no debe usar Firebase'),
      );
      expect(modelo.enUbicacion('A1', 'Disponible').single.local!.id, 2);
      expect(modelo.sinUbicacion, 3);
      locales.cambiarEstado(2, 'Entregado');
      expect(modelo.enUbicacion('A1', 'Disponible'), isEmpty);
      expect(modelo.enUbicacion('A1', 'Entregado').length, 1);
      modelo.dispose();
      locales.dispose();
      sesion.dispose();
    },
  );

  test('Snapshots actualizan edificio/estado, mantienen String y no usan coordenadas', () async {
    final locales = PublicacionesViewModel();
    final sesion = SesionMapaPrueba();
    final repo = RepositorioMapaPrueba();
    final modelo = MapaViewModel(
      locales: locales,
      sesion: sesion,
      crearRepositorio: () => repo,
    );
    expect(modelo.cargando, isTrue);
    repo.eventos.add([
      publicacion('doc-abc', 'A1'),
      publicacion('doc-xyz', 'D1'),
    ]);
    await Future<void>.delayed(Duration.zero);
    expect(modelo.cargando, isFalse);
    expect(modelo.enUbicacion('A1', 'Disponible').single.remota!.id, 'doc-abc');
    expect(modelo.enUbicacion('A1', 'Disponible').single.local, isNull);
    expect(modelo.sinUbicacion, 1);
    repo.eventos.add([publicacion('doc-abc', 'G', estado: 'Reclamado')]);
    await Future<void>.delayed(Duration.zero);
    expect(modelo.enUbicacion('A1', 'Todos'), isEmpty);
    expect(modelo.enUbicacion('G', 'Reclamado').length, 1);
    repo.eventos.add([]);
    await Future<void>.delayed(Duration.zero);
    expect(modelo.publicaciones, isEmpty);
    expect(modelo.error, isNull);
    modelo.dispose();
    await repo.eventos.close();
    locales.dispose();
    sesion.dispose();
  });

  test(
    'Error permite reintentar y cerrar sesión vacía y cancela la escucha',
    () async {
      final locales = PublicacionesViewModel();
      final sesion = SesionMapaPrueba();
      final repo = RepositorioMapaPrueba();
      final modelo = MapaViewModel(
        locales: locales,
        sesion: sesion,
        crearRepositorio: () => repo,
      );
      repo.eventos.addError(StateError('sin red'));
      await Future<void>.delayed(Duration.zero);
      expect(modelo.error, isNotNull);
      expect(modelo.cargando, isFalse);
      modelo.recargar();
      repo.eventos.add([publicacion('remoto', 'A1')]);
      await Future<void>.delayed(Duration.zero);
      expect(modelo.error, isNull);
      expect(modelo.publicaciones.length, 1);
      sesion.cerrar();
      expect(modelo.publicaciones, isEmpty);
      expect(repo.eventos.hasListener, isFalse);
      repo.eventos.add([publicacion('anterior', 'A1')]);
      await Future<void>.delayed(Duration.zero);
      expect(modelo.publicaciones, isEmpty);
      modelo.dispose();
      await repo.eventos.close();
      locales.dispose();
      sesion.dispose();
    },
  );
}

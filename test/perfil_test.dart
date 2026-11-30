import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ufind/models/firestore/modelos_firestore.dart';
import 'package:ufind/models/usuario_perfil.dart';
import 'package:ufind/repositories/firestore/contratos_firestore.dart';
import 'package:ufind/repositories/local_usuarios_repository.dart';
import 'package:ufind/viewmodels/perfil_viewmodel.dart';
import 'package:ufind/viewmodels/session_controller.dart';
import 'package:ufind/viewmodels/usuarios_viewmodel.dart';

class SesionPerfilPrueba extends SessionController {
  String? usuario = 'uid-a';
  UsuarioPerfil? visible;
  @override
  bool get accesoReal => usuario != null;
  @override
  bool get accesoListo => usuario != null;
  @override
  bool get esDemo => false;
  @override
  String? get uid => usuario;
  @override
  String? get correo => usuario == null ? null : '$usuario@aloe.ulima.edu.pe';
  @override
  String? get rol => 'estudiante';
  @override
  void actualizarDatosPerfilRemoto(UsuarioPerfil perfil) {
    visible = perfil;
  }

  void cambiar(String? id) {
    usuario = id;
    notifyListeners();
  }
}

class PerfilesPrueba implements PerfilesRemotos {
  final eventos = StreamController<PerfilFirestore?>.broadcast();
  PerfilFirestore? almacenado = const PerfilFirestore(
    id: 'uid-a',
    nombre: 'Nombre inicial',
    correo: 'uid-a@aloe.ulima.edu.pe',
    rol: 'estudiante',
    foto: 'https://example.com/avatar.png',
  );
  int escrituras = 0;
  bool fallar = false;
  Completer<void>? espera;
  @override
  Stream<PerfilFirestore?> observarPropio() => eventos.stream;
  void emitir() => eventos.add(almacenado);
  @override
  Future<void> crearPropio({
    required String nombre,
    String carrera = '',
    String telefono = '',
    String foto = '',
  }) => throw StateError('No debe crear documentos');
  @override
  Future<void> actualizarPropio({
    required String nombre,
    required String carrera,
    required String telefono,
    required String foto,
  }) async {
    escrituras++;
    if (espera != null) await espera!.future;
    if (fallar) throw StateError('Sin permisos');
    final previo = almacenado!;
    almacenado = PerfilFirestore(
      id: previo.id,
      correo: previo.correo,
      rol: previo.rol,
      nombre: nombre,
      carrera: carrera,
      telefono: telefono,
      foto: foto,
    );
    emitir();
  }
}

Future<void> turno() => Future<void>.delayed(Duration.zero);

void main() {
  late UsuariosViewModel locales;
  late SesionPerfilPrueba sesion;
  late PerfilesPrueba repo;
  late PerfilViewModel modelo;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    locales = UsuariosViewModel(
      repository: LocalUsuariosRepository(
        await SharedPreferences.getInstance(),
      ),
    );
    await locales.cargar();
    sesion = SesionPerfilPrueba();
    repo = PerfilesPrueba();
    modelo = PerfilViewModel(
      sesion: sesion,
      locales: locales,
      crearRepositorio: () => repo,
    );
  });
  tearDown(() async {
    modelo.dispose();
    sesion.dispose();
    locales.dispose();
    await repo.eventos.close();
  });

  test(
    'Carga, guarda solo campos permitidos y persiste al volver a consultar',
    () async {
      expect(modelo.cargando, isTrue);
      repo.emitir();
      await turno();
      expect(
        await modelo.guardar(
          nombre: '  Ana Pérez ',
          carrera: ' Sistemas ',
          telefono: '999888777',
          foto: 'file:/foto-local.jpg',
        ),
        isTrue,
      );
      expect(repo.almacenado!.id, 'uid-a');
      expect(repo.almacenado!.correo, 'uid-a@aloe.ulima.edu.pe');
      expect(repo.almacenado!.rol, 'estudiante');
      // La selección se entrega al repositorio para subirla; la sesión recibe
      // la referencia remota determinista, nunca una ruta de otro dispositivo.
      expect(repo.almacenado!.foto, 'file:/foto-local.jpg');
      expect(sesion.visible!.foto, 'firestore://fotos_perfiles/uid-a');
      expect(sesion.visible!.nombre, 'Ana Pérez');
      expect(locales.buscarPorCorreo(sesion.correo!), isNull);
      modelo.cargar();
      repo.emitir();
      await turno();
      expect(modelo.perfil!.nombre, 'Ana Pérez');
      expect(modelo.perfil!.carrera, 'Sistemas');
      expect(modelo.perfil!.telefono, '999888777');
    },
  );

  test(
    'Error y perfil ausente bloquean guardado; reintento recupera',
    () async {
      repo.eventos.addError(StateError('sin red'));
      await turno();
      expect(modelo.error, isNotNull);
      expect(modelo.cargando, isFalse);
      expect(
        await modelo.guardar(
          nombre: 'Nombre',
          carrera: '',
          telefono: '',
          foto: '',
        ),
        isFalse,
      );
      modelo.cargar();
      repo.eventos.add(null);
      await turno();
      expect(modelo.perfil, isNull);
      modelo.cargar();
      repo.emitir();
      await turno();
      repo.fallar = true;
      expect(
        await modelo.guardar(
          nombre: 'Nombre',
          carrera: '',
          telefono: '',
          foto: '',
        ),
        isFalse,
      );
      expect(modelo.guardando, isFalse);
      expect(modelo.error, isNotNull);
      expect(sesion.visible, isNull);
      repo.fallar = false;
      expect(
        await modelo.guardar(
          nombre: 'Nombre',
          carrera: '',
          telefono: '',
          foto: '',
        ),
        isTrue,
      );
    },
  );

  test('Cambio de sesión cancela escucha y descarta guardado tardío', () async {
    repo.emitir();
    await turno();
    repo.espera = Completer<void>();
    final guardado = modelo.guardar(
      nombre: 'Nombre',
      carrera: '',
      telefono: '',
      foto: '',
    );
    expect(modelo.guardando, isTrue);
    expect(
      await modelo.guardar(
        nombre: 'Duplicado',
        carrera: '',
        telefono: '',
        foto: '',
      ),
      isFalse,
    );
    sesion.cambiar('uid-b');
    expect(modelo.perfil, isNull);
    expect(repo.eventos.hasListener, isFalse);
    repo.espera!.complete();
    expect(await guardado, isFalse);
    expect(sesion.visible, isNull);
    sesion.cambiar(
      'uid-a',
    ); // No reutilizar un editor abierto por una sesión anterior.
    expect(modelo.sesionVigente, isFalse);
  });

  test('Rechaza UID ajeno, datos inválidos y referencias locales', () async {
    repo.eventos.add(
      const PerfilFirestore(
        id: 'otro',
        nombre: 'Otro',
        correo: 'otro@aloe.ulima.edu.pe',
        rol: 'estudiante',
      ),
    );
    await turno();
    expect(modelo.perfil, isNull);
    repo.emitir();
    await turno();
    expect(
      await modelo.guardar(nombre: 'ab', carrera: '', telefono: '', foto: ''),
      isFalse,
    );
    expect(repo.escrituras, 0);
    expect(
      await modelo.guardar(
        nombre: 'Nombre',
        carrera: '',
        telefono: '',
        foto: '/storage/local.jpg',
      ),
      isTrue,
    );
    expect(repo.almacenado!.foto, '');
  });

  test('Demo persiste localmente sin invocar Firebase', () async {
    final demo = SessionController()..ingresarDemo('demo@aloe.ulima.edu.pe');
    final editor = PerfilViewModel(
      sesion: demo,
      locales: locales,
      crearRepositorio: () => throw StateError('Firebase prohibido en demo'),
    );
    expect(
      await editor.guardar(
        nombre: 'Demo editado',
        carrera: 'Ingeniería',
        telefono: '',
        foto: 'file:/foto.jpg',
      ),
      isTrue,
    );
    await locales.cargar();
    expect(locales.buscarPorCorreo(demo.correo!)!.foto, 'file:/foto.jpg');
    expect(demo.nombre, 'Demo editado');
    expect(demo.uid, isNull);
    editor.dispose();
    demo.dispose();
  });
}

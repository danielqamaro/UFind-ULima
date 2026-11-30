import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ufind/models/firestore/modelos_firestore.dart';
import 'package:ufind/services/firestore/firestore_base.dart';

import 'contratos_firestore.dart';

import 'package:ufind/services/fotos_remotas_service.dart';

Future<String> _foto(
  WriteBatch lote,
  FirebaseFirestore db,
  String coleccion,
  String id,
  String ruta, {
  bool limpiar = true,
}) async {
  final datos = await FotosRemotasService.preparar(ruta);
  final ref = db.collection(coleccion).doc(id);
  if (datos != null) {
    lote.set(ref, datos);
    return FotosRemotasService.referencia(coleccion, id);
  }
  if (limpiar && ruta.isEmpty) lote.delete(ref);
  return ruta;
}

class FirebasePerfilesRepository implements PerfilesRemotos {
  final FirestoreBase base;

  FirebasePerfilesRepository(this.base);

  @override
  Stream<PerfilFirestore?> observarPropio() => base.usuarios
      .doc(base.usuario.uid)
      .snapshots()
      .map((doc) => doc.exists ? PerfilFirestore.desdeDocumento(doc) : null);

  @override
  Future<void> crearPropio({
    required String nombre,
    String carrera = '',
    String telefono = '',
    String foto = '',
  }) async {
    final u = base.usuario;
    final ref = base.usuarios.doc(u.uid);

    await base.db.runTransaction((tx) async {
      if ((await tx.get(ref)).exists) return;

      tx.set(ref, {
        'nombre': nombre.trim(),
        'correo': u.email!,
        'carrera': carrera.trim(),
        'telefono': telefono.trim(),
        'foto': foto,
        'rol': 'estudiante',
        'fechaRegistro': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> actualizarPropio({
    required String nombre,
    required String carrera,
    required String telefono,
    required String foto,
  }) async {
    final lote = base.db.batch();
    final uid = base.usuario.uid;
    final remota = await _foto(lote, base.db, 'fotos_perfiles', uid, foto);
    lote.update(base.usuarios.doc(uid), {
      'nombre': nombre.trim(),
      'carrera': carrera.trim(),
      'telefono': telefono.trim(),
      'foto': remota,
    });
    await lote.commit();
  }
}

class FirebasePublicacionesRepository implements PublicacionesRemotas {
  final FirestoreBase base;

  FirebasePublicacionesRepository(this.base);

  @override
  Stream<List<PublicacionFirestore>> observar() =>
      base.publicaciones.snapshots().map(
        (snap) => snap.docs.map(PublicacionFirestore.desdeDocumento).toList(),
      );

  // IMPORTANTE: este método recibe una PublicacionFirestore.
  @override
  Future<String> crear(PublicacionFirestore publicacion) async {
    final uid = base.usuario.uid;
    final ref = base.publicaciones.doc();
    final lote = base.db.batch();
    final foto = await _foto(
      lote,
      base.db,
      'fotos_publicaciones',
      ref.id,
      publicacion.fotografia,
      limpiar: false,
    );
    lote.set(ref, {
      ...publicacion.camposEditables(),
      'fotografia': foto,
      'estado': 'Disponible',
      'usuarioId': uid,
      'fechaRegistro': FieldValue.serverTimestamp(),
    });
    await lote.commit();

    return ref.id;
  }

  @override
  Future<void> actualizar(PublicacionFirestore publicacion) async {
    final lote = base.db.batch();
    final foto = await _foto(
      lote,
      base.db,
      'fotos_publicaciones',
      publicacion.id,
      publicacion.fotografia,
    );
    lote.update(base.publicaciones.doc(publicacion.id), {
      ...publicacion.camposEditables(),
      'fotografia': foto,
    });
    await lote.commit();
  }

  @override
  Future<void> eliminar(String id) async {
    final lote = base.db.batch();
    lote.delete(base.publicaciones.doc(id));
    lote.delete(base.db.collection('fotos_publicaciones').doc(id));
    await lote.commit();
  }
}

class FirebaseSolicitudesRepository implements SolicitudesRemotas {
  final FirestoreBase base;

  FirebaseSolicitudesRepository(this.base);

  Stream<List<SolicitudFirestore>> _observar(
    Query<Map<String, dynamic>> query,
  ) => query.snapshots().map(
    (snap) => snap.docs.map(SolicitudFirestore.desdeDocumento).toList(),
  );

  @override
  Stream<List<SolicitudFirestore>> observarPropias() => _observar(
    base.solicitudes.where('usuarioId', isEqualTo: base.usuario.uid),
  );

  @override
  Stream<List<SolicitudFirestore>> observarTodas() =>
      _observar(base.solicitudes);

  @override
  Future<String> crear({
    required String objetoId,
    required String nombreSolicitante,
    required String descripcion,
    String telefono = '',
    String fotoEvidencia = '',
  }) async {
    final u = base.usuario;

    // Un ID determinista evita que dos envíos simultáneos
    // creen dos solicitudes pendientes para el mismo objeto.
    final ref = base.solicitudes.doc('${u.uid}__$objetoId');
    final objetoRef = base.publicaciones.doc(objetoId);
    final imagen = await FotosRemotasService.preparar(fotoEvidencia);
    final fotoRef = base.db.collection('fotos_evidencias').doc(ref.id);
    final rutaFoto = imagen == null
        ? fotoEvidencia
        : FotosRemotasService.referencia('fotos_evidencias', ref.id);

    await base.db.runTransaction((tx) async {
      final objeto = await tx.get(objetoRef);
      final solicitudExistente = await tx.get(ref);

      if (!objeto.exists || objeto.data()?['estado'] != 'Disponible') {
        throw StateError('El objeto ya no está disponible.');
      }

      if (solicitudExistente.exists) {
        throw StateError('Ya tienes una solicitud para este objeto.');
      }

      tx.set(ref, {
        'objetoId': objetoId,
        'objetoNombre': objeto.data()!['nombre'],
        'usuarioId': u.uid,
        'correo': u.email!,
        'nombreSolicitante': nombreSolicitante.trim(),
        'telefono': telefono.trim(),
        'descripcion': descripcion.trim(),
        'fotoEvidencia': rutaFoto,
        'fecha': FieldValue.serverTimestamp(),
        'estado': 'Pendiente',
        'motivoRechazo': '',
        'fechaResolucion': null,
        'notificacionLeida': false,
      });
      if (imagen != null) tx.set(fotoRef, imagen);
    });

    return ref.id;
  }

  @override
  Future<void> resolver(
    String id, {
    required bool aprobar,
    String motivo = '',
  }) async {
    if (!aprobar && motivo.trim().isEmpty) {
      throw ArgumentError('Indica el motivo de rechazo.');
    }

    final ref = base.solicitudes.doc(id);

    await base.db.runTransaction((tx) async {
      final solicitud = await tx.get(ref);

      if (!solicitud.exists || solicitud.data()?['estado'] != 'Pendiente') {
        throw StateError('La solicitud ya no está pendiente.');
      }

      if (aprobar) {
        final objetoRef = base.publicaciones.doc(
          solicitud.data()!['objetoId'] as String,
        );

        final objeto = await tx.get(objetoRef);

        if (!objeto.exists || objeto.data()?['estado'] != 'Disponible') {
          throw StateError('El objeto ya no está disponible.');
        }

        // Actualización atómica de la publicación.
        tx.update(objetoRef, {'estado': 'Reclamado'});
      }

      tx.update(ref, {
        'estado': aprobar ? 'Aprobada' : 'Rechazada',
        'motivoRechazo': aprobar ? '' : motivo.trim(),
        'fechaResolucion': FieldValue.serverTimestamp(),
        'notificacionLeida': false,
      });
    });
  }

  @override
  Future<void> marcarLeida(String id) =>
      base.solicitudes.doc(id).update({'notificacionLeida': true});
}

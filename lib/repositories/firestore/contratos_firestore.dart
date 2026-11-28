import 'package:ufind/models/firestore/modelos_firestore.dart';

abstract class PerfilesRemotos {
  Stream<PerfilFirestore?> observarPropio();
  Future<void> crearPropio({required String nombre, String carrera = '',
    String telefono = '', String foto = ''});
  Future<void> actualizarPropio({required String nombre, required String carrera,
    required String telefono, required String foto});
}

abstract class PublicacionesRemotas {
  Stream<List<PublicacionFirestore>> observar();
  Future<String> crear(PublicacionFirestore publicacion);
  Future<void> actualizar(PublicacionFirestore publicacion);
  Future<void> eliminar(String id);
}

abstract class SolicitudesRemotas {
  Stream<List<SolicitudFirestore>> observarPropias();
  Stream<List<SolicitudFirestore>> observarTodas();
  Future<String> crear({required String objetoId, required String nombreSolicitante,
    required String descripcion, String telefono = '', String fotoEvidencia = ''});
  Future<void> resolver(String id, {required bool aprobar, String motivo = ''});
  Future<void> marcarLeida(String id);
}

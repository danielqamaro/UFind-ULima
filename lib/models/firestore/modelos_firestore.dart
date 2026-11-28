import 'package:cloud_firestore/cloud_firestore.dart';

// Los IDs son los IDs de documento, no contadores locales.
// Las fechas del servidor pueden ser nulas en snapshots de escrituras pendientes.
DateTime? _fecha(dynamic valor) => valor is Timestamp ? valor.toDate() : null;
String _texto(Map<String, dynamic> datos, String campo) =>
    datos[campo] as String? ?? '';

class PerfilFirestore {
  final String id, nombre, correo, carrera, telefono, foto, rol;
  final DateTime? fechaRegistro;

  const PerfilFirestore({required this.id, required this.nombre,
    required this.correo, required this.rol, this.carrera = '',
    this.telefono = '', this.foto = '', this.fechaRegistro});

  factory PerfilFirestore.desdeDocumento(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return PerfilFirestore(id: doc.id, nombre: _texto(d, 'nombre'),
      correo: _texto(d, 'correo'), carrera: _texto(d, 'carrera'),
      telefono: _texto(d, 'telefono'), foto: _texto(d, 'foto'),
      rol: _texto(d, 'rol'), fechaRegistro: _fecha(d['fechaRegistro']));
  }
}

class PublicacionFirestore {
  final String id, nombre, categoria, descripcion, ubicacion, estado, tipo,
      usuario, contacto, edificio, piso, referencia, fotografia, usuarioId;
  final double latitud, longitud;
  final DateTime fecha;
  final DateTime? fechaRegistro;

  const PublicacionFirestore({this.id = '', required this.nombre,
    required this.categoria, required this.descripcion, required this.fecha,
    required this.ubicacion, this.estado = 'Disponible', required this.tipo,
    this.usuario = '', this.contacto = '', this.edificio = '', this.piso = '',
    this.referencia = '', this.fotografia = '', required this.latitud,
    required this.longitud, this.usuarioId = '', this.fechaRegistro});

  factory PublicacionFirestore.desdeDocumento(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return PublicacionFirestore(id: doc.id, nombre: _texto(d, 'nombre'),
      categoria: _texto(d, 'categoria'), descripcion: _texto(d, 'descripcion'),
      fecha: (d['fecha'] as Timestamp).toDate(), ubicacion: _texto(d, 'ubicacion'),
      estado: _texto(d, 'estado'), tipo: _texto(d, 'tipo'),
      usuario: _texto(d, 'usuario'), contacto: _texto(d, 'contacto'),
      edificio: _texto(d, 'edificio'), piso: _texto(d, 'piso'),
      referencia: _texto(d, 'referencia'), fotografia: _texto(d, 'fotografia'),
      latitud: (d['latitud'] as num).toDouble(),
      longitud: (d['longitud'] as num).toDouble(),
      usuarioId: _texto(d, 'usuarioId'), fechaRegistro: _fecha(d['fechaRegistro']));
  }

  // No incluye propietario, fecha de creación ni ID: los controla el repositorio.
  Map<String, dynamic> camposEditables() => {
    'nombre': nombre, 'categoria': categoria, 'descripcion': descripcion,
    'fecha': Timestamp.fromDate(fecha), 'ubicacion': ubicacion, 'estado': estado,
    'tipo': tipo, 'usuario': usuario, 'contacto': contacto, 'edificio': edificio,
    'piso': piso, 'referencia': referencia, 'fotografia': fotografia,
    'latitud': latitud, 'longitud': longitud,
  };
}

class SolicitudFirestore {
  final String id, objetoId, objetoNombre, usuarioId, correo,
      nombreSolicitante, telefono, descripcion, fotoEvidencia, estado, motivoRechazo;
  final DateTime? fecha, fechaResolucion;
  final bool notificacionLeida;

  const SolicitudFirestore({required this.id, required this.objetoId,
    required this.objetoNombre, required this.usuarioId, required this.correo,
    required this.nombreSolicitante, required this.telefono, required this.descripcion,
    required this.fotoEvidencia, required this.estado, required this.motivoRechazo,
    this.fecha, this.fechaResolucion, required this.notificacionLeida});

  factory SolicitudFirestore.desdeDocumento(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return SolicitudFirestore(id: doc.id, objetoId: _texto(d, 'objetoId'),
      objetoNombre: _texto(d, 'objetoNombre'), usuarioId: _texto(d, 'usuarioId'),
      correo: _texto(d, 'correo'), nombreSolicitante: _texto(d, 'nombreSolicitante'),
      telefono: _texto(d, 'telefono'), descripcion: _texto(d, 'descripcion'),
      fotoEvidencia: _texto(d, 'fotoEvidencia'), estado: _texto(d, 'estado'),
      motivoRechazo: _texto(d, 'motivoRechazo'), fecha: _fecha(d['fecha']),
      fechaResolucion: _fecha(d['fechaResolucion']),
      notificacionLeida: d['notificacionLeida'] as bool? ?? false);
  }
}

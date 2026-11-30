import 'package:latlong2/latlong.dart';

import 'objeto_publicacion.dart';
import 'firestore/modelos_firestore.dart';
import 'ubicacion_campus.dart';

/// Adaptación solo para lectura. Conserva ambos modelos y sus IDs originales.
class PublicacionMapa {
  final ObjetoPublicacion? local;
  final PublicacionFirestore? remota;

  const PublicacionMapa.local(ObjetoPublicacion objeto)
    : local = objeto,
      remota = null;
  const PublicacionMapa.remota(PublicacionFirestore objeto)
    : local = null,
      remota = objeto;

  String get nombre => remota?.nombre ?? local!.nombre;
  String get categoria => remota?.categoria ?? local!.categoria;
  String get estado => remota?.estado ?? local!.estado;
  String get fotografia => remota?.fotografia ?? local!.fotografia;
  String get edificio => remota?.edificio ?? local!.edificio;
  String get ubicacion => remota?.ubicacion ?? local!.ubicacion;
  UbicacionCampus? get ubicacionCampus =>
      relacionarUbicacion(edificio: edificio, ubicacion: ubicacion);
  LatLng? get puntoRegistrado {
    final punto = LatLng(
      remota?.latitud ?? local!.latitud,
      remota?.longitud ?? local!.longitud,
    );
    return puntoValidoParaRegistro(punto) ? punto : null;
  }

  String get piso => remota?.piso ?? local!.piso;
  String get referencia => remota?.referencia ?? local!.referencia;
  String get descripcion => remota?.descripcion ?? local!.descripcion;
  String get usuario => remota?.usuario ?? local!.usuario;
  String get contacto => remota?.contacto ?? local!.contacto;
  String get fecha {
    final fecha = remota?.fecha;
    if (remota == null) return local!.fecha;
    if (fecha == null) return '';
    return '${fecha.day.toString().padLeft(2, '0')}/'
        '${fecha.month.toString().padLeft(2, '0')}/${fecha.year}';
  }
}

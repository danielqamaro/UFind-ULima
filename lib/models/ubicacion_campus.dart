import 'package:latlong2/latlong.dart';

class UbicacionCampus {
  final String id, nombre;
  final double? latitud, longitud;
  final List<String> alias;

  const UbicacionCampus(
    this.id,
    this.nombre,
    this.latitud,
    this.longitud, {
    this.alias = const [],
  });

  const UbicacionCampus.pendiente(this.id, this.nombre, {this.alias = const []})
    : latitud = null,
      longitud = null;

  bool get verificada => latitud != null && longitud != null;
  LatLng? get punto => verificada ? LatLng(latitud!, longitud!) : null;
  String get nombreCorto => id == 'BIBLIOTECA'
      ? 'Bibl.'
      : id == 'PARQUE_CRUZ_DEL_SUR'
      ? 'Parque'
      : id;
}

// Fuentes y ubicaciones pendientes: docs/MAPAS.md.
const ubicacionesCampus = [
  UbicacionCampus(
    'A1',
    'Edificio A1',
    -12.08430,
    -76.97283,
    alias: ['Pabellón V'],
  ),
  UbicacionCampus(
    'A2',
    'Edificio A2',
    -12.08465,
    -76.97274,
    alias: ['Pabellón C'],
  ),
  UbicacionCampus('B', 'Edificio B', -12.08415, -76.97253),
  UbicacionCampus(
    'C',
    'Edificio C',
    -12.08423,
    -76.97208,
    alias: ['Pabellón H'],
  ),
  UbicacionCampus.pendiente('D1', 'Edificio D1'),
  UbicacionCampus.pendiente('D2', 'Edificio D2'),
  UbicacionCampus(
    'D3',
    'Edificio D3',
    -12.08473,
    -76.97187,
    alias: ['Pabellón F'],
  ),
  UbicacionCampus(
    'E1',
    'Edificio E1',
    -12.08504,
    -76.97202,
    alias: ['Pabellón E'],
  ),
  UbicacionCampus(
    'E2',
    'Edificio E2',
    -12.08527,
    -76.97220,
    alias: ['Pabellón E1'],
  ),
  UbicacionCampus(
    'E3',
    'Edificio E3',
    -12.08539,
    -76.97196,
    alias: ['Pabellón LL'],
  ),
  UbicacionCampus('F1', 'Edificio F1', -12.084290, -76.971231),
  UbicacionCampus(
    'F2',
    'Edificio F2',
    -12.08417,
    -76.97078,
    alias: ['Pabellón CH', 'Cafetería F2', 'Cafetería del edificio F2'],
  ),
  UbicacionCampus(
    'G',
    'Edificio G',
    -12.08398,
    -76.97058,
    alias: ['Pabellón I', 'Explanada del Edificio G'],
  ),
  UbicacionCampus(
    'H',
    'Edificio H',
    -12.08425,
    -76.97025,
    alias: ['Pabellón Q'],
  ),
  UbicacionCampus('I1', 'Edificio I1', -12.08463, -76.97065),
  UbicacionCampus(
    'I2',
    'Edificio I2',
    -12.08453,
    -76.97041,
    alias: ['Pabellón S'],
  ),
  UbicacionCampus(
    'J',
    'Edificio J',
    -12.08539,
    -76.97163,
    alias: ['Pabellón D'],
  ),
  UbicacionCampus(
    'K',
    'Edificio K',
    -12.08563,
    -76.97174,
    alias: ['Pabellón O'],
  ),
  UbicacionCampus(
    'L1',
    'Edificio L1',
    -12.08562,
    -76.97149,
    alias: ['Pabellón Wb'],
  ),
  UbicacionCampus(
    'L2',
    'Edificio L2',
    -12.08574,
    -76.97157,
    alias: ['Pabellón Wc'],
  ),
  UbicacionCampus(
    'L3',
    'Edificio L3',
    -12.08566,
    -76.97130,
    alias: ['Pabellón Wa'],
  ),
  // Centroides de las geometrías OSM verificadas; método y fuentes en MAPAS.md.
  UbicacionCampus(
    'N',
    'Edificio N',
    -12.085839,
    -76.970444,
    alias: ['Pabellón R'],
  ),
  UbicacionCampus(
    'O1',
    'Edificio O1',
    -12.085026,
    -76.969868,
    alias: ['Torre O1', 'Torre A'],
  ),
  UbicacionCampus(
    'O2',
    'Edificio O2',
    -12.085344,
    -76.969873,
    alias: ['Torre O2', 'Torre B'],
  ),
  UbicacionCampus('P', 'Edificio P', -12.08663, -76.96895),
  UbicacionCampus(
    'BIBLIOTECA',
    'Biblioteca Antonio Pinilla',
    -12.08492,
    -76.97115,
    alias: [
      'Biblioteca',
      'Biblioteca de Universidad de Lima',
      'M',
      'Edificio M',
    ],
  ),
  // Nombres conocidos sin punto geográfico: se pueden buscar y consultar.
  UbicacionCampus.pendiente(
    'CAFETERIA_O',
    'Cafetería del edificio O',
    alias: ['Cafetería O'],
  ),
  UbicacionCampus.pendiente('CAFETERIA_PRINCIPAL', 'Cafetería principal'),
  UbicacionCampus.pendiente('QUIOSCO_A', 'Quiosco A'),
  UbicacionCampus.pendiente('QUIOSCO_B', 'Quiosco B'),
  UbicacionCampus.pendiente('QUIOSCO_C', 'Quiosco C'),
  UbicacionCampus.pendiente('LOSA_DEPORTIVA', 'Losa deportiva multiusos'),
  UbicacionCampus(
    'PARQUE_CRUZ_DEL_SUR',
    'Parque Cruz del Sur',
    -12.08647,
    -76.97015,
  ),
];

List<UbicacionCampus> obtenerUbicacionesVerificadas() =>
    ubicacionesCampus.where((u) => u.verificada).toList();

// Zonas de registro alrededor de las referencias de edificios. El catálogo
// no contiene un perímetro topográfico ni delimita las calles del campus.
const radioRegistroCampusMetros = 12.0;

final edificiosParaRegistro = List<UbicacionCampus>.unmodifiable(
  ubicacionesCampus.where((u) => u.verificada && u.id != 'PARQUE_CRUZ_DEL_SUR'),
);

bool puntoValidoParaRegistro(LatLng punto) {
  final lat = punto.latitude;
  final lng = punto.longitude;
  if (!lat.isFinite || !lng.isFinite || lat.abs() > 90 || lng.abs() > 180) {
    return false;
  }
  const distancia = Distance(roundResult: false);
  return edificiosParaRegistro.any(
    (edificio) =>
        distancia.as(LengthUnit.Meter, edificio.punto!, punto) <=
        radioRegistroCampusMetros,
  );
}

UbicacionCampus? buscarUbicacionPorId(String id) {
  for (final ubicacion in ubicacionesCampus) {
    if (_normalizar(ubicacion.id) == _normalizar(id)) return ubicacion;
  }
  return null;
}

List<UbicacionCampus> buscarUbicaciones(String consulta) {
  final texto = _normalizar(consulta);
  if (texto.isEmpty) return [];
  return ubicacionesCampus
      .where(
        (u) => [
          u.id,
          u.nombre,
          ...u.alias,
        ].any((n) => _normalizar(n).contains(texto)),
      )
      .toList();
}

// Solo acepta nombres completos. Nunca interpreta coordenadas ni proximidad.
UbicacionCampus? relacionarUbicacion({
  required String edificio,
  required String ubicacion,
}) {
  final porEdificio = buscarUbicacion(edificio);
  final porTexto = buscarUbicacion(ubicacion);
  if (porEdificio != null &&
      porTexto != null &&
      porEdificio.id != porTexto.id) {
    return null; // Datos contradictorios: conservar los textos para revisión.
  }
  return porEdificio ?? porTexto;
}

String _normalizar(String texto) => texto
    .trim()
    .toUpperCase()
    .replaceAll('Ó', 'O')
    .replaceAll('Í', 'I')
    .replaceAll('É', 'E')
    .replaceAll('Á', 'A')
    .replaceAll('Ú', 'U')
    .replaceAll('Ü', 'U')
    .replaceAll(RegExp('[\u0300-\u036f]'), '')
    .replaceAll(RegExp(r'\s+'), ' ');

UbicacionCampus? buscarUbicacion(String edificio) {
  final texto = _normalizar(edificio);
  for (final ubicacion in ubicacionesCampus) {
    final nombres = [ubicacion.id, ubicacion.nombre, ...ubicacion.alias];
    if (nombres.any((nombre) => _normalizar(nombre) == texto)) return ubicacion;
  }
  // No se usan coincidencias parciales ni la ubicación más cercana.
  return null;
}

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:ufind/models/objeto_publicacion.dart';
import 'package:ufind/models/ubicacion_campus.dart';

class MapaBase extends StatelessWidget {
  static const centroUlima = LatLng(-12.08470, -76.97115);
  final LatLng centroInicial;
  final double zoomInicial;
  final LatLng? puntoSeleccionado;
  final String? ubicacionSeleccionadaId;
  final bool mostrarZonasRegistro;
  final void Function(UbicacionCampus)? onUbicacionTap;
  final void Function(LatLng)? onMapaTap;
  final MapController? mapController;

  const MapaBase({
    super.key,
    // Compatibilidad con el selector administrativo. No genera marcadores.
    List<ObjetoPublicacion> objetos = const [],
    this.centroInicial = centroUlima,
    this.zoomInicial = 17,
    this.puntoSeleccionado,
    this.ubicacionSeleccionadaId,
    this.mostrarZonasRegistro = false,
    this.onUbicacionTap,
    this.onMapaTap,
    this.mapController,
  });

  @override
  Widget build(BuildContext context) {
    final marcadores = obtenerUbicacionesVerificadas().map((ubicacion) {
      final seleccionada = ubicacion.id == ubicacionSeleccionadaId;
      return Marker(
        point: ubicacion.punto!,
        width: ubicacion.nombreCorto.length > 3 ? 60 : 44,
        height: 48,
        child: Semantics(
          button: true,
          selected: seleccionada,
          label: ubicacion.nombre,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onUbicacionTap == null
                ? null
                : () => onUbicacionTap!(ubicacion),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                decoration: BoxDecoration(
                  color: seleccionada
                      ? const Color(0xFFF36F21)
                      : Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFF36F21),
                    width: seleccionada ? 3 : 2,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 3,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  ubicacion.nombreCorto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: seleccionada
                        ? Colors.black
                        : Theme.of(context).colorScheme.onSurface,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }).toList();
    // Se mantiene la selección manual del administrador.
    if (puntoSeleccionado != null) {
      marcadores.add(
        Marker(
          point: puntoSeleccionado!,
          width: 52,
          height: 52,
          child: const Icon(
            Icons.add_location_alt,
            color: Colors.blue,
            size: 44,
          ),
        ),
      );
    }
    return FlutterMap(
      mapController: mapController,
      options: MapOptions(
        initialCenter: centroInicial,
        initialZoom: zoomInicial,
        minZoom: 15,
        maxZoom: 20,
        onTap: onMapaTap == null ? null : (_, punto) => onMapaTap!(punto),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'pe.edu.ulima.lostfound',
          maxNativeZoom: 19,
        ),
        if (mostrarZonasRegistro)
          IgnorePointer(
            child: CircleLayer(
              circles: [
                for (final edificio in edificiosParaRegistro)
                  CircleMarker(
                    point: edificio.punto!,
                    radius: radioRegistroCampusMetros,
                    useRadiusInMeter: true,
                    color: const Color(0x33F36F21),
                    borderColor: const Color(0xFFF36F21),
                    borderStrokeWidth: 1,
                  ),
              ],
            ),
          ),
        MarkerLayer(markers: marcadores),
        Align(
          alignment: Alignment.centerRight,
          child: Builder(
            builder: (context) => Card(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Acercar mapa',
                    icon: const Icon(Icons.add),
                    onPressed: () {
                      final camera = MapCamera.of(context);
                      MapController.of(context)
                          .move(camera.center, (camera.zoom + 1).clamp(15, 20));
                    },
                  ),
                  IconButton(
                    tooltip: 'Alejar mapa',
                    icon: const Icon(Icons.remove),
                    onPressed: () {
                      final camera = MapCamera.of(context);
                      MapController.of(context)
                          .move(camera.center, (camera.zoom - 1).clamp(15, 20));
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        const Align(
          alignment: Alignment.bottomLeft,
          child: ColoredBox(
            color: Colors.white,
            child: Padding(
              padding: EdgeInsets.all(4),
              child: Text(
                '© OpenStreetMap contributors\nopenstreetmap.org/copyright',
                style: TextStyle(fontSize: 10, color: Colors.black),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

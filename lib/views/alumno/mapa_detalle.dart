import 'package:flutter/material.dart';
import 'package:ufind/models/objeto_publicacion.dart';
import 'package:ufind/models/publicacion_mapa.dart';
import 'package:ufind/views/widgets/mapa_base.dart';

class MapaDetalleScreen extends StatelessWidget {
  final PublicacionMapa publicacion;
  MapaDetalleScreen({super.key, required ObjetoPublicacion objeto})
    : publicacion = PublicacionMapa.local(objeto);
  const MapaDetalleScreen.publicacion({super.key, required this.publicacion});

  @override
  Widget build(BuildContext context) {
    final ubicacion = publicacion.ubicacionCampus;
    final punto = ubicacion?.verificada == true
        ? publicacion.puntoRegistrado
        : null;
    final centro = punto ?? ubicacion?.punto;
    return Scaffold(
      appBar: AppBar(title: const Text('Ubicación del objeto')),
      body: SafeArea(
        child: Column(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.45,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ubicacion?.nombre ??
                          (publicacion.edificio.trim().isEmpty
                              ? 'Ubicación del objeto'
                              : publicacion.edificio),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text('Piso: ${publicacion.piso}'),
                    Text('Referencia: ${publicacion.referencia}'),
                    if (publicacion.ubicacion.isNotEmpty)
                      Text(publicacion.ubicacion),
                    if (publicacion.edificio.isNotEmpty &&
                        publicacion.edificio != ubicacion?.nombre)
                      Text('Edificio registrado: ${publicacion.edificio}'),
                    if (ubicacion?.verificada != true)
                      const Text(
                        'Ubicación pendiente de verificación. Conservamos la información registrada.',
                      ),
                  ],
                ),
              ),
            ),
            if (centro != null)
              Expanded(
                child: MapaBase(
                  centroInicial: centro,
                  zoomInicial: 19,
                  ubicacionSeleccionadaId: ubicacion?.id,
                  puntoSeleccionado: punto,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

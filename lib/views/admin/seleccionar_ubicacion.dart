import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:ufind/models/ubicacion_campus.dart';
import 'package:ufind/views/widgets/mapa_base.dart';

class SeleccionarUbicacionScreen extends StatefulWidget {
  final UbicacionCampus? edificio;
  final LatLng? ubicacionInicial;

  const SeleccionarUbicacionScreen({
    super.key,
    this.edificio,
    this.ubicacionInicial,
  });

  @override
  State<SeleccionarUbicacionScreen> createState() =>
      _SeleccionarUbicacionScreenState();
}

class _SeleccionarUbicacionScreenState
    extends State<SeleccionarUbicacionScreen> {
  LatLng? _ubicacionSeleccionada;

  @override
  void initState() {
    super.initState();
    final punto = widget.ubicacionInicial;
    if (punto != null && puntoValidoParaRegistro(punto)) {
      _ubicacionSeleccionada = punto;
    }
  }

  void _seleccionarPunto(LatLng punto) {
    final mensajes = ScaffoldMessenger.of(context);
    mensajes.hideCurrentSnackBar();
    if (!puntoValidoParaRegistro(punto)) {
      mensajes.showSnackBar(
        const SnackBar(
          content: Text(
            'Elige un punto dentro de una zona marcada del campus.',
          ),
        ),
      );
      return;
    }
    setState(() => _ubicacionSeleccionada = punto);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Seleccionar ubicación')),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            color: const Color(0xFF202328),
            child: Text(
              widget.edificio == null
                  ? 'Toca una zona marcada para indicar dónde se encontró el objeto.'
                  : '${widget.edificio!.nombre} seleccionado. Toca una zona marcada para precisar la ubicación.',
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            child: MapaBase(
              centroInicial:
                  _ubicacionSeleccionada ??
                  widget.edificio?.punto ??
                  MapaBase.centroUlima,
              zoomInicial: widget.edificio == null ? 17 : 19,
              puntoSeleccionado: _ubicacionSeleccionada,
              ubicacionSeleccionadaId: widget.edificio?.id,
              mostrarZonasRegistro: true,
              onMapaTap: _seleccionarPunto,
              onUbicacionTap: (edificio) => _seleccionarPunto(edificio.punto!),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            color: const Color(0xFF1C1F24),
            child: ElevatedButton.icon(
              onPressed: _ubicacionSeleccionada == null
                  ? null
                  : () => Navigator.pop(context, _ubicacionSeleccionada),
              icon: const Icon(Icons.check),
              label: const Text('Confirmar ubicación'),
            ),
          ),
        ],
      ),
    );
  }
}

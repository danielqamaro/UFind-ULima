import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:ufind/app/app_dependencies.dart';
import 'package:ufind/models/ubicacion_campus.dart';
import 'package:ufind/models/publicacion_mapa.dart';
import 'package:ufind/repositories/firestore/repositorios_firestore.dart';
import 'package:ufind/services/firestore/firestore_base.dart';
import 'package:ufind/viewmodels/mapa_viewmodel.dart';
import 'package:ufind/views/widgets/mapa_base.dart';
import 'package:ufind/views/widgets/foto_objeto.dart';
import 'package:ufind/views/widgets/etiqueta_estado.dart';

import 'detalle_objeto.dart';

class MapaCampusScreen extends StatefulWidget {
  final AppDependencies dependencias;
  const MapaCampusScreen({super.key, required this.dependencias});

  @override
  State<MapaCampusScreen> createState() => _MapaCampusScreenState();
}

class _MapaCampusScreenState extends State<MapaCampusScreen> {
  late final MapaViewModel _modelo;
  final _mapController = MapController();
  final _busqueda = TextEditingController();
  String? _seleccionadaId;

  @override
  void initState() {
    super.initState();
    _modelo = MapaViewModel(
      locales: widget.dependencias.publicaciones,
      sesion: widget.dependencias.sesion,
      crearRepositorio: () => FirebasePublicacionesRepository(FirestoreBase()),
    );
  }

  @override
  void dispose() {
    _modelo.dispose();
    _mapController.dispose();
    _busqueda.dispose();
    super.dispose();
  }

  void _abrirUbicacion(UbicacionCampus ubicacion) {
    FocusScope.of(context).unfocus();
    setState(() {
      _seleccionadaId = ubicacion.id;
      _busqueda.clear();
    });
    if (ubicacion.verificada) {
      _mapController.move(LatLng(ubicacion.latitud!, ubicacion.longitud!), 19);
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.75,
        child: _ObjetosUbicacion(
          ubicacion: ubicacion,
          modelo: _modelo,
          dependencias: widget.dependencias,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Mapa del campus'),
      actions: [
        ListenableBuilder(
          listenable: _modelo,
          builder: (context, _) => IconButton(
            tooltip: 'Información de ubicaciones',
            icon: const Icon(Icons.info_outline),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('Ubicaciones del campus'),
                content: Text(
                  '${obtenerUbicacionesVerificadas().length} puntos verificados. '
                  '${_modelo.sinUbicacion} publicaciones sin punto verificado. '
                  'Busca una zona pendiente para consultar sus publicaciones. '
                  'Acerca el mapa para distinguir edificios próximos.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Entendido'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          ListenableBuilder(
            listenable: _modelo,
            builder: (context, _) => Column(
              children: [
                if (_modelo.cargando) const LinearProgressIndicator(),
                if (_modelo.error != null)
                  ListTile(
                    title: Text(_modelo.error!),
                    trailing: IconButton(
                      onPressed: _modelo.recargar,
                      tooltip: 'Reintentar',
                      icon: const Icon(Icons.refresh),
                    ),
                  ),
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: Text('Explora los objetos encontrados por edificio'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _busqueda,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Buscar edificio o zona',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _busqueda.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpiar búsqueda',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(_busqueda.clear),
                      ),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                  MapaBase(
                    zoomInicial: 18,
                  mapController: _mapController,
                  ubicacionSeleccionadaId: _seleccionadaId,
                  onUbicacionTap: _abrirUbicacion,
                ),
                if (_busqueda.text.trim().isNotEmpty)
                  Align(
                    alignment: Alignment.topCenter,
                    child: _resultadosBusqueda(),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _resultadosBusqueda() {
    final resultados = buscarUbicaciones(_busqueda.text);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.3,
      ),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        clipBehavior: Clip.antiAlias,
        child: resultados.isEmpty
            ? const ListTile(title: Text('No encontramos esa ubicación'))
            : ListView.builder(
                shrinkWrap: true,
                itemCount: resultados.length,
                itemBuilder: (_, i) {
                  final u = resultados[i];
                  return ListTile(
                    leading: Icon(
                      u.verificada
                          ? Icons.location_on_outlined
                          : Icons.schedule,
                      color: const Color(0xFFF36F21),
                    ),
                    title: Text(u.nombre),
                    subtitle: u.verificada
                        ? null
                        : const Text('Punto pendiente de verificación'),
                    onTap: () => _abrirUbicacion(u),
                  );
                },
              ),
      ),
    );
  }
}

class _ObjetosUbicacion extends StatefulWidget {
  final UbicacionCampus ubicacion;
  final MapaViewModel modelo;
  final AppDependencies dependencias;
  const _ObjetosUbicacion({
    required this.ubicacion,
    required this.modelo,
    required this.dependencias,
  });

  @override
  State<_ObjetosUbicacion> createState() => _ObjetosUbicacionState();
}

class _ObjetosUbicacionState extends State<_ObjetosUbicacion> {
  String _estado = 'Disponible';

  void _abrirDetalle(PublicacionMapa objeto) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => objeto.remota == null
            ? DetalleObjetoScreen(
                objeto: objeto.local!,
                dependencias: widget.dependencias,
              )
            : DetalleObjetoScreen.remoto(
                publicacion: objeto.remota!,
                dependencias: widget.dependencias,
              ),
      ),
    );
  }

  Widget _tarjeta(PublicacionMapa objeto) => Card(
    child: ListTile(
      leading: SizedBox(
        width: 56,
        child: FotoObjeto(ruta: objeto.fotografia, alto: 56),
      ),
      title: Text(objeto.nombre),
      subtitle: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(objeto.categoria),
          EtiquetaEstado(estado: objeto.estado),
        ],
      ),
      isThreeLine: true,
      onTap: () => _abrirDetalle(objeto),
    ),
  );

  Widget _contenido(List<PublicacionMapa> objetos, int total) {
    final modelo = widget.modelo;
    if (modelo.cargando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (modelo.error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(modelo.error!),
            TextButton(
              onPressed: modelo.recargar,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }
    if (objetos.isEmpty) {
      return Center(
        child: Text(
          total == 0
              ? 'No hay objetos registrados en esta ubicación'
              : 'No hay objetos con el estado seleccionado.',
        ),
      );
    }
    return ListView.builder(
      itemCount: objetos.length,
      itemBuilder: (_, indice) => _tarjeta(objetos[indice]),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.modelo,
    builder: (context, _) {
      final objetos = widget.modelo.enUbicacion(widget.ubicacion.id, _estado);
      final total = widget.modelo
          .enUbicacion(widget.ubicacion.id, 'Todos')
          .length;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.ubicacion.nombre,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text('$total publicaciones · ${objetos.length} en este filtro'),
              if (!widget.ubicacion.verificada)
                const Text(
                  'Punto pendiente de verificación',
                  style: TextStyle(fontSize: 12),
                ),
              DropdownButton<String>(
                value: _estado,
                isExpanded: true,
                items: ['Disponible', 'Reclamado', 'Entregado', 'Todos']
                    .map(
                      (estado) =>
                          DropdownMenuItem(value: estado, child: Text(estado)),
                    )
                    .toList(),
                onChanged: (estado) {
                  if (estado != null) setState(() => _estado = estado);
                },
              ),
              Expanded(child: _contenido(objetos, total)),
            ],
          ),
        ),
      );
    },
  );
}

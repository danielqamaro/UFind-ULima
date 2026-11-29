import 'package:flutter/material.dart';
import 'package:ufind/models/firestore/modelos_firestore.dart';
import 'package:ufind/viewmodels/catalogo_remoto_viewmodel.dart';
import 'package:ufind/views/widgets/foto_objeto.dart';

/// Catálogo para sesiones Firebase. Mantiene los IDs String fuera del flujo demo.
class CatalogoRemoto extends StatefulWidget {
  const CatalogoRemoto({
    super.key,
    this.soloRecientes = false,
    required this.viewModel,
  });

  final bool soloRecientes;
  final CatalogoRemotoViewModel viewModel;

  @override
  State<CatalogoRemoto> createState() => _CatalogoRemotoState();
}

class _CatalogoRemotoState extends State<CatalogoRemoto> {
  String _busqueda = '';
  String _categoria = 'TodasS';
  DateTimeRange? _fechas;

  static const _categorias = [
    'Todas',
    'Tecnología',
    'Mochilas',
    'Llaves',
    'Documentos',
    'Ropa',
    'Otros',
  ];

  @override
  Widget build(BuildContext context) {
    final contenido = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.soloRecientes) ...[
          TextField(
            decoration: const InputDecoration(
              hintText: 'Buscar por nombre',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (valor) => setState(() => _busqueda = valor),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              DropdownButton<String>(
                value: _categoria,
                items: [
                  for (final c in _categorias)
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
                onChanged: (valor) =>
                    setState(() => _categoria = valor ?? 'Todas'),
              ),
              TextButton.icon(
                onPressed: () async {
                  final seleccion = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                    initialDateRange: _fechas,
                  );
                  if (mounted && seleccion != null) {
                    setState(() => _fechas = seleccion);
                  }
                },
                icon: const Icon(Icons.date_range_outlined),
                label: Text(_fechas == null ? 'Fechas' : 'Cambiar fechas'),
              ),
              if (_fechas != null)
                IconButton(
                  tooltip: 'Quitar filtro de fecha',
                  onPressed: () => setState(() => _fechas = null),
                  icon: const Icon(Icons.close),
                ),
            ],
          ),
        ],
        ListenableBuilder(
          listenable: widget.viewModel,
          builder: (context, _) {
            if (widget.viewModel.error != null) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No se pudo cargar el catálogo. Revisa tu conexión o permisos.',
                ),
              );
            }
            if (widget.viewModel.cargando) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              );
            }
            final objetos = widget.soloRecientes
                ? widget.viewModel.recientes()
                : widget.viewModel.filtrar(
                    busqueda: _busqueda,
                    categoria: _categoria,
                    fechas: _fechas,
                  );
            if (objetos.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Text('No hay objetos que coincidan con la búsqueda.'),
              );
            }
            return Column(
              children: [
                for (final objeto in objetos)
                  Card(
                    child: ListTile(
                      leading: SizedBox(
                        width: 72,
                        child: FotoObjeto(ruta: objeto.fotografia, alto: 72),
                      ),
                      title: Text(objeto.nombre),
                      subtitle: Text(
                        '${objeto.categoria} · ${objeto.ubicacion}\n${objeto.estado}',
                      ),
                      isThreeLine: true,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => _DetalleRemoto(objeto: objeto),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
    if (widget.soloRecientes) return contenido;
    return Scaffold(
      appBar: AppBar(title: const Text('Objetos encontrados')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [contenido],
        ),
      ),
    );
  }
}

class _DetalleRemoto extends StatelessWidget {
  const _DetalleRemoto({required this.objeto});
  final PublicacionFirestore objeto;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detalle del objeto')),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        FotoObjeto(ruta: objeto.fotografia, alto: 280),
        const SizedBox(height: 16),
        Text(objeto.nombre, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(objeto.descripcion),
        const SizedBox(height: 12),
        Text('Categoría: ${objeto.categoria}'),
        Text('Estado: ${objeto.estado}'),
        Text('Ubicación: ${objeto.ubicacion}'),
        Text(
          'Fecha: ${objeto.fecha.day}/${objeto.fecha.month}/${objeto.fecha.year}',
        ),
      ],
    ),
  );
}

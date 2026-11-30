import 'package:flutter/material.dart';
import 'package:ufind/models/firestore/modelos_firestore.dart';
import 'package:ufind/viewmodels/catalogo_remoto_viewmodel.dart';
import 'package:ufind/views/widgets/categoria_item.dart';
import 'package:ufind/views/widgets/etiqueta_estado.dart';
import 'package:ufind/views/widgets/foto_objeto.dart';
import 'package:ufind/views/widgets/objeto_card.dart';

/// Catálogo real: conserva los IDs String de Firestore fuera del modo demo.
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
  final _busquedaController = TextEditingController();
  String _categoria = 'Todas';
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
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  String _formatoFecha(DateTime fecha) =>
      '${fecha.day.toString().padLeft(2, '0')}/'
      '${fecha.month.toString().padLeft(2, '0')}/${fecha.year}';

  IconData _iconoCategoria(String categoria) => switch (categoria) {
    'Tecnología' => Icons.devices,
    'Mochilas' => Icons.backpack_outlined,
    'Llaves' => Icons.key,
    'Documentos' => Icons.badge_outlined,
    'Ropa' => Icons.checkroom,
    'Otros' => Icons.inventory_2_outlined,
    _ => Icons.apps,
  };

  Future<void> _filtrarPorFecha() async {
    FocusScope.of(context).unfocus();
    final seleccion = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100, 12, 31),
      initialDateRange: _fechas,
      helpText: 'Filtrar por fecha',
      cancelText: 'Cancelar',
      confirmText: 'Aplicar',
    );
    if (mounted && seleccion != null) setState(() => _fechas = seleccion);
  }

  Widget _tarjeta(PublicacionFirestore objeto) => ObjetoCardContenido(
    nombre: objeto.nombre,
    categoria: objeto.categoria,
    descripcion: objeto.descripcion,
    ubicacion: objeto.ubicacion,
    fecha: _formatoFecha(objeto.fecha),
    fotografia: objeto.fotografia,
    estado: objeto.estado,
    onTap: () => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => _DetalleRemoto(objeto: objeto)),
    ),
  );

  Widget _resultados() => ListenableBuilder(
    listenable: widget.viewModel,
    builder: (context, _) {
      if (widget.viewModel.error != null) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'No se pudo cargar el catálogo. Revisa tu conexión o permisos.',
              textAlign: TextAlign.center,
            ),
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
              busqueda: _busquedaController.text,
              categoria: _categoria,
              fechas: _fechas,
            );
      if (objetos.isEmpty) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _fechas == null ? 'No se encontraron publicaciones.' : 'No hay objetos que coincidan con las fechas y filtros seleccionados.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        );
      }
      if (widget.soloRecientes) {
        return Column(
          children: [for (final objeto in objetos) _tarjeta(objeto)],
        );
      }
      return ListView.builder(
        itemCount: objetos.length,
        itemBuilder: (context, index) => _tarjeta(objetos[index]),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    if (widget.soloRecientes) return _resultados();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Objetos encontrados'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton.filledTonal(
              tooltip: 'Filtrar por fecha',
              isSelected: _fechas != null,
              icon: const Icon(Icons.date_range_outlined),
              selectedIcon: const Icon(Icons.event_available_rounded),
              onPressed: _filtrarPorFecha,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            children: [
              TextField(
                controller: _busquedaController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Buscar por nombre',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _busquedaController.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _busquedaController.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
              if (_fechas != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Material(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                    child: Row(
                      children: [
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Icon(Icons.date_range_outlined, size: 22),
                        ),
                        Expanded(
                          child: Text(
                            DateUtils.isSameDay(_fechas!.start, _fechas!.end)
                                ? 'Fecha: ${_formatoFecha(_fechas!.start)}'
                                : '${_formatoFecha(_fechas!.start)} – ${_formatoFecha(_fechas!.end)}',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onPrimaryContainer,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Quitar filtro de fecha',
                          onPressed: () => setState(() => _fechas = null),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              SizedBox(
                height: 78,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _categorias.length,
                  itemBuilder: (context, index) {
                    final categoria = _categorias[index];
                    return CategoriaItem(
                      icono: _iconoCategoria(categoria),
                      nombre: categoria,
                      seleccionado: _categoria == categoria,
                      onTap: () => setState(() => _categoria = categoria),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Expanded(child: _resultados()),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetalleRemoto extends StatelessWidget {
  const _DetalleRemoto({required this.objeto});
  final PublicacionFirestore objeto;

  Widget _dato(
    BuildContext context,
    IconData icono,
    String titulo,
    String valor,
  ) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, color: Theme.of(context).colorScheme.primary, size: 26),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 3),
              Text(valor, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Detalle del objeto')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          FotoObjeto(ruta: objeto.fotografia, alto: 290),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              Chip(
                avatar: const Icon(Icons.category_outlined, size: 20),
                label: Text(objeto.categoria),
              ),
              EtiquetaEstado(estado: objeto.estado),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            objeto.nombre,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(17),
              child: Column(
                children: [
                  _dato(
                    context,
                    Icons.description_outlined,
                    'Descripción',
                    objeto.descripcion,
                  ),
                  _dato(
                    context,
                    Icons.calendar_today_outlined,
                    'Fecha',
                    '${objeto.fecha.day.toString().padLeft(2, '0')}/'
                        '${objeto.fecha.month.toString().padLeft(2, '0')}/${objeto.fecha.year}',
                  ),
                  _dato(
                    context,
                    Icons.location_on_outlined,
                    'Ubicación',
                    objeto.ubicacion,
                  ),
                  if (objeto.edificio.isNotEmpty)
                    _dato(
                      context,
                      Icons.apartment_outlined,
                      'Edificio',
                      objeto.edificio,
                    ),
                  if (objeto.piso.isNotEmpty)
                    _dato(context, Icons.layers_outlined, 'Zona', objeto.piso),
                  if (objeto.referencia.isNotEmpty)
                    _dato(
                      context,
                      Icons.near_me_outlined,
                      'Referencia',
                      objeto.referencia,
                    ),
                  if (objeto.usuario.isNotEmpty)
                    _dato(
                      context,
                      Icons.person_outline,
                      'Publicado por',
                      objeto.usuario,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

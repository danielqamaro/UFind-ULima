import 'package:flutter/material.dart';
import 'package:ufind/app/app_dependencies.dart';
import 'package:ufind/models/firestore/modelos_firestore.dart';
import 'package:ufind/views/admin/formulario_publicacion.dart';
import 'package:ufind/viewmodels/admin_publicaciones_viewmodel.dart';

class GestionPublicacionesScreen extends StatefulWidget {
  final AdminPublicacionesViewModel viewModel;
  final AppDependencies dependencias;

  const GestionPublicacionesScreen({super.key, required this.viewModel, required this.dependencias});

  @override
  State<GestionPublicacionesScreen> createState() =>
      _GestionPublicacionesScreenState();
}

class _GestionPublicacionesScreenState
    extends State<GestionPublicacionesScreen> {
  final TextEditingController _busquedaController = TextEditingController();
  final List<String> _estados = const [
    'Todos',
    'Disponible',
    'Reclamado',
    'Entregado',
  ];

  String _estadoSeleccionado = 'Todos';

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  Color _colorEstado(String estado) {
    if (estado == 'Entregado') {
      return Colors.green;
    }
    if (estado == 'Reclamado') {
      return Colors.amber;
    }
    return const Color(0xFFF36F21);
  }

  String _formatearFecha(DateTime fecha) =>
      '${fecha.day.toString().padLeft(2, '0')}/'
      '${fecha.month.toString().padLeft(2, '0')}/${fecha.year}';

  // Ejecuta una operación remota y muestra el resultado al usuario.
  Future<void> _ejecutar(Future<void> Function() accion, String exito) async {
    try {
      await accion();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(exito)),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AdminPublicacionesViewModel.mensajeError(error))),
      );
    }
  }

  void _mostrarDetalle(PublicacionFirestore objeto) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (bottomSheetContext) {
        Widget dato(String titulo, String valor) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(valor.isEmpty ? '—' : valor),
                ],
              ),
            );

        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                objeto.nombre,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              dato('Estado', objeto.estado),
              dato('Categoría', objeto.categoria),
              dato('Descripción', objeto.descripcion),
              dato('Fecha', _formatearFecha(objeto.fecha)),
              dato('Ubicación', objeto.ubicacion),
              dato('Referencia', objeto.referencia),
              dato(
                'Coordenadas',
                '${objeto.latitud.toStringAsFixed(6)}, '
                    '${objeto.longitud.toStringAsFixed(6)}',
              ),
              dato('Contacto', objeto.contacto),
            ],
          ),
        );
      },
    );
  }

  void _seleccionarFiltro() {
    showModalBottomSheet(
      context: context,
      builder: (bottomSheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Filtrar por estado',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              for (final estado in _estados)
                ListTile(
                  title: Text(estado),
                  trailing: _estadoSeleccionado == estado
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () {
                    setState(() {
                      _estadoSeleccionado = estado;
                    });
                    Navigator.pop(bottomSheetContext);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  void _confirmarEliminacion(PublicacionFirestore objeto) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Eliminar publicación'),
          content: Text('¿Deseas eliminar definitivamente “${objeto.nombre}”?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _ejecutar(
                  () => widget.viewModel.eliminar(objeto.id),
                  'Publicación eliminada.',
                );
              },
              child: const Text(
                'Eliminar',
                style: TextStyle(color: Color(0xFFFF6B6B)),
              ),
            ),
          ],
        );
      },
    );
  }

  void _confirmarEstado(PublicacionFirestore objeto, String nuevoEstado) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Cambiar estado'),
          content: Text(
            '¿Deseas cambiar “${objeto.nombre}” de '
            '${objeto.estado} a $nuevoEstado?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _ejecutar(
                  () => widget.viewModel.cambiarEstado(objeto, nuevoEstado),
                  'Estado actualizado a $nuevoEstado.',
                );
              },
              child: const Text('Confirmar'),
            ),
          ],
        );
      },
    );
  }

  void _seleccionarEstado(PublicacionFirestore objeto) {
    const estados = ['Disponible', 'Reclamado', 'Entregado'];

    showModalBottomSheet(
      context: context,
      builder: (bottomSheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Nuevo estado',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              for (final estado in estados)
                ListTile(
                  leading: Icon(
                    Icons.circle,
                    color: _colorEstado(estado),
                    size: 16,
                  ),
                  title: Text(estado),
                  trailing: objeto.estado == estado
                      ? const Icon(Icons.check)
                      : null,
                  onTap: objeto.estado == estado
                      ? null
                      : () {
                          Navigator.pop(bottomSheetContext);
                          _confirmarEstado(objeto, estado);
                        },
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gestión de publicaciones')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(
            children: [
              TextField(
                controller: _busquedaController,
                onChanged: (valor) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Buscar por objeto o edificio',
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
              const SizedBox(height: 10),
              Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  onTap: _seleccionarFiltro,
                  leading: const Icon(
                    Icons.filter_list,
                    color: Color(0xFFF36F21),
                  ),
                  title: const Text('Estado'),
                  subtitle: Text(_estadoSeleccionado),
                  trailing: const Icon(Icons.expand_more),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListenableBuilder(
                  listenable: widget.viewModel,
                  builder: (context, child) {
                    final viewModel = widget.viewModel;

                    if (viewModel.cargando) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (viewModel.error != null) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(viewModel.error!, textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: viewModel.reintentar,
                              child: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      );
                    }

                    final publicaciones = viewModel.filtrar(
                      busqueda: _busquedaController.text,
                      estado: _estadoSeleccionado,
                    );

                    if (publicaciones.isEmpty) {
                      return Center(
                        child: Text(
                          viewModel.publicaciones.isEmpty
                              ? 'Todavía no hay publicaciones registradas.'
                              : 'No hay publicaciones para este filtro.',
                        ),
                      );
                    }

                    return ListView.builder(
                      itemCount: publicaciones.length,
                      itemBuilder: (context, index) {
                        final objeto = publicaciones[index];

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        objeto.nombre,
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      objeto.estado,
                                      style: TextStyle(
                                        color: _colorEstado(objeto.estado),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${objeto.categoria} • ${objeto.edificio}',
                                  style: Theme.of(context).textTheme.bodyLarge,
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextButton.icon(
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  FormularioPublicacionScreen(
                                                    viewModel: widget.viewModel,
                                                    dependencias: widget.dependencias,
                                                    objeto: objeto,
                                                  ),
                                            ),
                                          );
                                        },
                                        icon: const Icon(Icons.edit_outlined),
                                        label: const Text('Editar'),
                                      ),
                                    ),
                                    Expanded(
                                      child: TextButton.icon(
                                        onPressed: () =>
                                            _seleccionarEstado(objeto),
                                        icon: const Icon(Icons.swap_horiz),
                                        label: const Text('Estado'),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Ver detalle',
                                      onPressed: () => _mostrarDetalle(objeto),
                                      icon: const Icon(
                                        Icons.visibility_outlined,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Eliminar',
                                      onPressed: () =>
                                          _confirmarEliminacion(objeto),
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: Color(0xFFFF6B6B),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

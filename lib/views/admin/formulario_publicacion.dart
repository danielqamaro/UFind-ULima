import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'package:ufind/services/fotos_remotas_service.dart';
import 'package:ufind/services/fotos_service.dart';
import 'package:ufind/views/widgets/foto_objeto.dart';

import 'package:latlong2/latlong.dart';
import 'package:ufind/app/app_dependencies.dart';
import 'package:ufind/models/firestore/modelos_firestore.dart';
import 'package:ufind/views/admin/seleccionar_ubicacion.dart';
import 'package:ufind/viewmodels/admin_publicaciones_viewmodel.dart';
import 'package:ufind/viewmodels/publicaciones_viewmodel.dart';

class FormularioPublicacionScreen extends StatefulWidget {
  final AdminPublicacionesViewModel viewModel;
  final AppDependencies dependencias;
  final PublicacionFirestore? objeto;

  const FormularioPublicacionScreen({
    super.key,
    required this.viewModel,
    required this.dependencias,
    this.objeto,
  });

  @override
  State<FormularioPublicacionScreen> createState() =>
      _FormularioPublicacionScreenState();
}

class _FormularioPublicacionScreenState
    extends State<FormularioPublicacionScreen> {
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _descripcionController = TextEditingController();
  final TextEditingController _fechaController = TextEditingController();
  final TextEditingController _edificioController = TextEditingController();
  final TextEditingController _pisoController = TextEditingController();
  final TextEditingController _referenciaController = TextEditingController();
  String _foto = '';
  bool _cargandoFoto = false;
  bool _guardando = false;
  DateTime _fecha = DateUtils.dateOnly(DateTime.now());

  final List<String> _categorias = const [
    'Tecnología',
    'Mochilas',
    'Llaves',
    'Documentos',
    'Ropa',
    'Otros',
  ];

  String _categoria = 'Tecnología';
  String _mensajeError = '';
  LatLng? _ubicacionMapa;

  bool get _esEdicion => widget.objeto != null;

  bool get _sesionReal => widget.dependencias.sesion.accesoReal;

  // En sesión real Firestore solo acepta fotos remotas (https:// o gs://).
  // Una foto nueva se sube a Storage; si falla, se conserva la anterior o
  // se guarda vacía (imagen genérica) para no perder la publicación.
  Future<({String ruta, bool subida})> _prepararFoto() async {
    if (!_sesionReal) return (ruta: _foto, subida: true);
    if (_foto.startsWith('https://') || _foto.startsWith('gs://')) {
      return (ruta: _foto, subida: true);
    }
    final anterior = widget.objeto?.fotografia ?? '';
    final respaldo =
        anterior.startsWith('https://') || anterior.startsWith('gs://')
            ? anterior
            : '';
    if (!_foto.startsWith('file:')) return (ruta: respaldo, subida: true);
    try {
      final ruta = await FotosRemotasService()
          .subirPublicacion(XFile(_foto.substring(5)))
          .timeout(const Duration(seconds: 30));
      return (ruta: ruta, subida: true);
    } catch (_) {
      return (ruta: respaldo, subida: false);
    }
  }

  // Coordenadas numéricas y dentro de rango, igual que exigen las reglas.
  bool _coordenadasValidas(LatLng punto) {
    final lat = punto.latitude;
    final lng = punto.longitude;
    return lat.isFinite &&
        lng.isFinite &&
        lat >= -90 &&
        lat <= 90 &&
        lng >= -180 &&
        lng <= 180 &&
        !(lat == 0 && lng == 0);
  }

  String _formatearFecha(DateTime fecha) =>
      '${fecha.day.toString().padLeft(2, '0')}/'
      '${fecha.month.toString().padLeft(2, '0')}/${fecha.year}';

  @override
  void initState() {
    super.initState();
    final objeto = widget.objeto;

    if (objeto != null) {
      _fecha = objeto.fecha;
      _nombreController.text = objeto.nombre;
      _descripcionController.text = objeto.descripcion;
      _edificioController.text = objeto.edificio;
      _pisoController.text = objeto.piso;
      _referenciaController.text = objeto.referencia;
      _foto = objeto.fotografia;
      _categoria = objeto.categoria;
      _ubicacionMapa = LatLng(objeto.latitud, objeto.longitud);
    }
    _fechaController.text = _formatearFecha(_fecha);
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    _fechaController.dispose();
    _edificioController.dispose();
    _pisoController.dispose();
    _referenciaController.dispose();

    super.dispose();
  }

  void _seleccionarCategoria() {
    showModalBottomSheet(
      context: context,
      builder: (bottomSheetContext) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Selecciona una categoría',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              for (final categoria in _categorias)
                ListTile(
                  leading: const Icon(
                    Icons.category_outlined,
                    color: Color(0xFFF36F21),
                  ),
                  title: Text(categoria),
                  trailing: _categoria == categoria
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () {
                    setState(() {
                      _categoria = categoria;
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

  Future<void> _abrirSelectorMapa() async {
    final resultado = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (context) => SeleccionarUbicacionScreen(
          viewModel: widget.dependencias.publicaciones,
          ubicacionInicial: _ubicacionMapa,
        ),
      ),
    );

    if (!mounted || resultado == null) {
      return;
    }

    setState(() {
      _ubicacionMapa = resultado;
    });
  }

  Future<void> _elegirFoto(ImageSource origen) async {
    setState(() => _cargandoFoto = true);
    try {
      final ruta = await FotosService().seleccionar(origen);
      if (ruta != null && mounted) setState(() => _foto = ruta);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo obtener la fotografía: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _cargandoFoto = false);
    }
  }

  Future<void> _elegirFecha() async {
    final hoy = DateTime.now();
    final primera = DateTime(2020);
    final ultima = DateTime(hoy.year + 1);
    final inicial = _fecha.isBefore(primera) || _fecha.isAfter(ultima) ? hoy : _fecha;
    final seleccion = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: primera,
      lastDate: ultima,
    );
    if (seleccion != null && mounted) {
      setState(() {
        _fecha = DateUtils.dateOnly(seleccion);
        _fechaController.text = _formatearFecha(_fecha);
      });
    }
  }

  bool _camposValidos() {
    return _nombreController.text.trim().isNotEmpty &&
        _descripcionController.text.trim().isNotEmpty &&
        _fechaController.text.trim().isNotEmpty &&
        _edificioController.text.trim().isNotEmpty &&
        _pisoController.text.trim().isNotEmpty &&
        _referenciaController.text.trim().isNotEmpty &&
        _ubicacionMapa != null;
  }

  void _guardar() {
    if (!_camposValidos()) {
      setState(() {
        _mensajeError = 'Completa los campos obligatorios y selecciona un punto en el mapa.';
      });
      return;
    }

    if (!_coordenadasValidas(_ubicacionMapa!)) {
      setState(() {
        _mensajeError = 'La ubicación seleccionada no es válida. Elige otro punto en el mapa.';
      });
      return;
    }

    setState(() {
      _mensajeError = '';
    });

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(_esEdicion ? 'Guardar cambios' : 'Registrar publicación'),
          content: Text(
            _esEdicion
                ? '¿Deseas actualizar esta publicación?'
                : '¿Deseas publicar este objeto para los estudiantes?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _enviar();
              },
              child: const Text('Confirmar'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _enviar() async {
    final punto = _ubicacionMapa!;
    final edificio = _edificioController.text.trim();
    final piso = _pisoController.text.trim();
    final anterior = widget.objeto;

    setState(() {
      _guardando = true;
      _mensajeError = '';
    });

    final foto = await _prepararFoto();
    if (!mounted) return;

    final publicacion = PublicacionFirestore(
      id: anterior?.id ?? '',
      nombre: _nombreController.text.trim(),
      categoria: _categoria,
      descripcion: _descripcionController.text.trim(),
      fecha: _fecha,
      ubicacion: '$edificio, $piso',
      estado: anterior?.estado ?? 'Disponible',
      tipo: anterior?.tipo ?? 'Encontrado',
      usuario: anterior?.usuario ?? 'Administración ULima',
      contacto: anterior?.contacto ??
          PublicacionesViewModel.contactoAdministracion,
      edificio: edificio,
      piso: piso,
      referencia: _referenciaController.text.trim(),
      fotografia: foto.ruta,
      latitud: punto.latitude,
      longitud: punto.longitude,
      usuarioId: anterior?.usuarioId ?? '',
      fechaRegistro: anterior?.fechaRegistro,
    );

    try {
      if (_esEdicion) {
        await widget.viewModel.actualizar(publicacion);
      } else {
        await widget.viewModel.crear(publicacion);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            !foto.subida
                ? 'Publicación guardada, pero no se pudo subir la foto.'
                : _esEdicion
                    ? 'Publicación actualizada.'
                    : 'Publicación creada.',
          ),
        ),
      );
      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _guardando = false;
        _mensajeError = AdminPublicacionesViewModel.mensajeError(error);
      });
    }
  }

  Widget _etiqueta(String texto) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(texto, style: Theme.of(context).textTheme.titleMedium),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_esEdicion ? 'Editar publicación' : 'Registrar objeto'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _etiqueta('Nombre del objeto *'),
            TextField(
              controller: _nombreController,
              decoration: const InputDecoration(
                hintText: 'Ejemplo: Mochila negra',
              ),
            ),
            const SizedBox(height: 18),
            _etiqueta('Categoría *'),
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                onTap: _seleccionarCategoria,
                leading: const Icon(
                  Icons.category_outlined,
                  color: Color(0xFFF36F21),
                ),
                title: Text(_categoria),
                trailing: const Icon(Icons.expand_more),
              ),
            ),
            const SizedBox(height: 18),
            _etiqueta('Descripción *'),
            TextField(
              controller: _descripcionController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: 'Características que permitan identificarlo',
              ),
            ),
            const SizedBox(height: 18),
            _etiqueta('Fecha *'),
            TextField(
              controller: _fechaController,
              readOnly: true,
              onTap: _elegirFecha,
              decoration: const InputDecoration(
                hintText: 'DD/MM/AAAA',
                prefixIcon: Icon(Icons.calendar_today_outlined),
              ),
            ),
            const SizedBox(height: 18),
            _etiqueta('Edificio *'),
            TextField(
              controller: _edificioController,
              decoration: const InputDecoration(
                hintText: 'Ejemplo: Biblioteca',
              ),
            ),
            const SizedBox(height: 18),
            _etiqueta('Piso o zona *'),
            TextField(
              controller: _pisoController,
              decoration: const InputDecoration(
                hintText: 'Ejemplo: Segundo piso',
              ),
            ),
            const SizedBox(height: 18),
            _etiqueta('Referencia adicional *'),
            TextField(
              controller: _referenciaController,
              decoration: const InputDecoration(
                hintText: 'Ejemplo: Cerca de la sala de lectura',
              ),
            ),
            const SizedBox(height: 18),
            _etiqueta('Fotografía (opcional)'),
            FotoObjeto(ruta: _foto, alto: 220),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _cargandoFoto
                      ? null
                      : () => _elegirFoto(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('Tomar foto'),
                ),
                OutlinedButton.icon(
                  onPressed: _cargandoFoto
                      ? null
                      : () => _elegirFoto(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Galería'),
                ),
              ],
            ),
            if (_cargandoFoto) const LinearProgressIndicator(),
            const SizedBox(height: 8),
            Text(
              _sesionReal
                  ? 'La foto se sube al servidor al guardar. Si no se puede subir, se guarda con una imagen genérica.'
                  : 'La foto se conserva en el almacenamiento privado de la aplicación.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 18),
            _etiqueta('Punto en el mapa *'),
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                onTap: _abrirSelectorMapa,
                leading: const Icon(
                  Icons.add_location_alt_outlined,
                  color: Color(0xFFF36F21),
                ),
                title: Text(
                  _ubicacionMapa == null
                      ? 'Seleccionar ubicación'
                      : 'Ubicación seleccionada',
                ),
                subtitle: _ubicacionMapa == null
                    ? const Text('Toca para abrir el mapa del campus')
                    : Text(
                        '${_ubicacionMapa!.latitude.toStringAsFixed(6)}, '
                        '${_ubicacionMapa!.longitude.toStringAsFixed(6)}',
                      ),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
            if (_mensajeError.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                _mensajeError,
                style: const TextStyle(color: Color(0xFFFF6B6B)),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: _cargandoFoto || _guardando ? null : _guardar,
                child: _guardando
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        _esEdicion ? 'Guardar cambios' : 'Crear publicación',
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

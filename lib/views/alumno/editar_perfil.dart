import 'package:flutter/material.dart';

import 'package:ufind/services/validadores.dart';
import 'package:ufind/app/app_dependencies.dart';
import 'package:ufind/views/widgets/foto_perfil.dart';
import 'package:ufind/views/widgets/selector_foto_perfil.dart';
import 'package:ufind/viewmodels/perfil_viewmodel.dart';
import 'package:ufind/repositories/firestore/contratos_firestore.dart';
import 'package:ufind/repositories/firestore/repositorios_firestore.dart';
import 'package:ufind/services/firestore/firestore_base.dart';

class EditarPerfilScreen extends StatefulWidget {
  const EditarPerfilScreen({
    super.key,
    required this.dependencias,
    this.crearRepositorio,
  });
  final AppDependencies dependencias;
  final PerfilesRemotos Function()? crearRepositorio;
  @override
  State<EditarPerfilScreen> createState() => _EditarPerfilScreenState();
}

class _EditarPerfilScreenState extends State<EditarPerfilScreen> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _carrera = TextEditingController();
  final _telefono = TextEditingController();
  String _foto = '';
  bool _procesandoFoto = false;
  late final PerfilViewModel _modelo;

  bool _cargado = false;
  @override
  void initState() {
    super.initState();
    final sesion = widget.dependencias.sesion;
    _modelo = PerfilViewModel(
      sesion: sesion,
      locales: widget.dependencias.usuarios,
      crearRepositorio:
          widget.crearRepositorio ??
          () {
            final base = FirestoreBase();
            if (base.usuario.uid != sesion.uid) {
              throw StateError('La sesión cambió.');
            }
            return FirebasePerfilesRepository(base);
          },
    );
    _modelo.addListener(_actualizarFormulario);
    _actualizarFormulario();
  }

  void _actualizarFormulario() {
    if (!mounted) return;
    final usuario = _modelo.perfil;
    if (!_cargado && usuario != null) {
      final sesion = widget.dependencias.sesion;
      _nombre.text = usuario.nombre;
      _correo.text = sesion.correo ?? '';
      _carrera.text = usuario.carrera;
      _telefono.text = usuario.telefono;
      _foto = usuario.foto;
      _cargado = true;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _modelo.removeListener(_actualizarFormulario);
    _modelo.dispose();
    _nombre.dispose();
    _correo.dispose();
    _carrera.dispose();
    _telefono.dispose();
    super.dispose();
  }

  Future<void> _elegirFoto() async {
    if (_procesandoFoto) return;
    setState(() => _procesandoFoto = true);
    try {
      final foto = await seleccionarFotoPerfil(context);
      if (mounted && foto != null) setState(() => _foto = foto);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is ArgumentError
                  ? '${error.message}'
                  : 'No fue posible abrir la cámara o la galería.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _procesandoFoto = false);
    }
  }

  Future<void> _guardar() async {
    if (_modelo.guardando ||
        _procesandoFoto ||
        !_form.currentState!.validate()) {
      return;
    }
    final guardado = await _modelo.guardar(
      nombre: _nombre.text,
      carrera: _carrera.text,
      telefono: _telefono.text,
      foto: _foto,
    );
    if (!mounted) return;
    if (guardado) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Editar mi perfil')),
    body: _modelo.cargando
        ? const Center(child: CircularProgressIndicator())
        : _modelo.perfil == null
        ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_modelo.error ?? 'Perfil no disponible'),
                if (_modelo.sesionVigente)
                  TextButton(
                    onPressed: _modelo.cargar,
                    child: const Text('Reintentar'),
                  ),
              ],
            ),
          )
        : SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 26),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              FotoPerfil(ruta: _foto, radio: 60),
                              Positioned(
                                right: -4,
                                bottom: -3,
                                child: IconButton.filled(
                                  tooltip: 'Cambiar foto de perfil',
                                  onPressed:
                                      _procesandoFoto || _modelo.guardando
                                      ? null
                                      : _elegirFoto,
                                  icon: const Icon(Icons.camera_alt_rounded),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 9),
                        TextButton.icon(
                          onPressed: _procesandoFoto || _modelo.guardando
                              ? null
                              : _elegirFoto,
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Cambiar fotografía'),
                        ),
                        if (_foto.isNotEmpty)
                          TextButton.icon(
                            onPressed: _modelo.guardando || _procesandoFoto
                                ? null
                                : () => setState(() => _foto = ''),
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Quitar foto'),
                          ),
                        const SizedBox(height: 18),
                        Text(
                          'Información personal',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 15),
                        TextFormField(
                          controller: _nombre,
                          maxLength: 150,
                          enabled: !_modelo.guardando,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Nombre completo *',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                          validator: (v) => (v?.trim().length ?? 0) < 3
                              ? 'El nombre debe tener al menos 3 caracteres'
                              : null,
                        ),
                        const SizedBox(height: 15),
                        TextFormField(
                          controller: _correo,
                          readOnly: true,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Correo institucional *',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                          validator: (v) =>
                              Validadores.esCorreoInstitucional(v?.trim() ?? '')
                              ? null
                              : 'Usa un correo @aloe.ulima.edu.pe',
                        ),
                        const SizedBox(height: 15),
                        TextFormField(
                          controller: _carrera,
                          maxLength: 150,
                          enabled: !_modelo.guardando,
                          decoration: const InputDecoration(
                            labelText: 'Carrera',
                            prefixIcon: Icon(Icons.school_outlined),
                          ),
                        ),
                        const SizedBox(height: 15),
                        TextFormField(
                          controller: _telefono,
                          enabled: !_modelo.guardando,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Teléfono (opcional)',
                            prefixIcon: Icon(Icons.phone_outlined),
                          ),
                          validator: (v) =>
                              (v == null ||
                                  v.trim().isEmpty ||
                                  RegExp(r'^\+?[0-9 ]{7,15}$')
                                      .hasMatch(v.trim()))
                              ? null
                              : 'Ingresa un número válido',
                        ),
                        const SizedBox(height: 17),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(15),
                            child: Text(
                              _modelo.esDemo
                                  ? 'Modo demo: los datos y la fotografía se guardan solo en este dispositivo.'
                                  : 'Nombre, carrera y teléfono se guardan en tu cuenta. '
                                        'La foto seleccionada es solo una vista previa: la subida aún no está habilitada. '
                                        'La vista previa no reemplaza tu foto remota. Quitar foto elimina la referencia al guardar.',
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (_modelo.error != null)
                          Text(
                            _modelo.error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        FilledButton.icon(
                          onPressed: _modelo.guardando || _procesandoFoto
                              ? null
                              : _guardar,
                          icon: const Icon(Icons.save_outlined),
                          label: Text(
                            _modelo.guardando
                                ? 'Guardando...'
                                : 'Guardar cambios',
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: _modelo.guardando
                              ? null
                              : () => Navigator.pop(context),
                          child: const Text('Cancelar'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
  );
}


import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'package:ufind/app/app_dependencies.dart';
import 'package:ufind/viewmodels/session_controller.dart';

class AccesoScreen extends StatefulWidget {
  const AccesoScreen({
    super.key,
    required this.dependencias,
    this.restaurar = false,
  });

  final AppDependencies dependencias;
  final bool restaurar;

  @override
  State<AccesoScreen> createState() => _AccesoScreenState();
}

class _AccesoScreenState extends State<AccesoScreen> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _carrera = TextEditingController();

  bool _ocupado = true;
  bool _camposInicializados = false;
  bool _firestoreActivado = false;

  String? _mensaje;

  SessionController get _sesion => widget.dependencias.sesion;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _iniciar();
    });
  }

  @override
  void dispose() {
    _nombre.dispose();
    _carrera.dispose();
    super.dispose();
  }

  void _ir(String ruta) {
    if (!mounted) return;

    Navigator.pushNamedAndRemoveUntil(
      context,
      ruta,
          (_) => false,
    );
  }

  Future<void> _iniciar() async {
    await _ejecutar(() async {
      if (widget.restaurar && !await _sesion.restaurarSesion()) {
        _ir('/bienvenida');
        return;
      }

      await _comprobar();
    });
  }

  Future<void> _comprobar() async {
    var estado = await _sesion.comprobarAcceso();

    if (!mounted) return;

    if (estado == EstadoAcceso.completarPerfil &&
        _sesion.tieneRegistroPendiente) {
      estado = await _sesion.completarPerfil(
        _sesion.nombreSugerido,
        _sesion.carreraSugerida,
      );

      if (!mounted) return;
    }

    if (estado == EstadoAcceso.sinSesion) {
      _ir('/login');
      return;
    }

    if (estado == EstadoAcceso.listo) {
      // Activar Firebase únicamente para sesiones reales.
      if (_sesion.accesoReal && !_firestoreActivado) {
        widget.dependencias.activarFirebase();
        _firestoreActivado = true;
      }

      _ir(_sesion.esAdministrador ? '/admin' : '/inicio');
      return;
    }

    if (estado == EstadoAcceso.completarPerfil &&
        !_camposInicializados) {
      _nombre.text = _sesion.nombreSugerido;
      _carrera.text = _sesion.carreraSugerida;
      _camposInicializados = true;
    }
  }

  Future<void> _ejecutar(
      Future<void> Function() operacion,
      ) async {
    if (!mounted) return;

    setState(() {
      _ocupado = true;
      _mensaje = null;
    });

    try {
      await operacion();
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() {
          _mensaje = switch (e.code) {
            'too-many-requests' =>
            'Demasiados intentos. Intenta más tarde.',
            'network-request-failed' =>
            'Sin conexión. Intenta de nuevo.',
            'user-disabled' || 'user-not-found' =>
            'Cuenta no disponible. Cierra sesión.',
            _ => 'No se pudo completar la autenticación (${e.code}).',
          };
        });
      }
    } on FirebaseException catch (e) {
      if (mounted) {
        setState(() {
          _mensaje = switch (e.code) {
            'permission-denied' =>
            'Firestore denegó el acceso. Comprueba las reglas publicadas.',
            'unavailable' =>
            'Firestore no está disponible. Comprueba internet.',
            _ => 'No se pudo acceder a Firestore (${e.code}).',
          };
        });
      }
    } catch (e) {
      debugPrint('Acceso UFind: $e');

      if (mounted) {
        setState(() {
          _mensaje =
          'No se pudo completar el acceso. Intenta nuevamente.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = _sesion.estado;
    final completar = estado == EstadoAcceso.completarPerfil;

    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Acceso a UFind'),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.person_outline,
                      size: 64,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 18),
                    Text(
                      completar
                          ? 'Completa tu perfil'
                          : 'Comprobando tu sesión',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    if (_sesion.correo != null)
                      Text(
                        _sesion.correo!,
                        textAlign: TextAlign.center,
                      ),
                    const SizedBox(height: 16),
                    if (_ocupado)
                      const Center(
                        child: CircularProgressIndicator(),
                      ),
                    if (!_ocupado && completar) ...[
                      const Text(
                        'Confirma tus datos para crear tu perfil de estudiante.',
                      ),
                      const SizedBox(height: 12),
                      Form(
                        key: _form,
                        child: Column(
                          children: [
                            TextFormField(
                              controller: _nombre,
                              maxLength: 150,
                              decoration: const InputDecoration(
                                labelText: 'Nombre completo',
                              ),
                              validator: (v) =>
                              (v?.trim().length ?? 0) < 3
                                  ? 'Escribe tu nombre completo'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _carrera,
                              maxLength: 150,
                              decoration: const InputDecoration(
                                labelText: 'Carrera (opcional)',
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton(
                        onPressed: () {
                          if (!_form.currentState!.validate()) return;

                          _ejecutar(() async {
                            await _sesion.completarPerfil(
                              _nombre.text,
                              _carrera.text,
                            );

                            await _comprobar();
                          });
                        },
                        child: const Text('Guardar perfil y continuar'),
                      ),
                    ],
                    if (!_ocupado && !completar)
                      FilledButton(
                        onPressed: _iniciar,
                        child: const Text('Reintentar'),
                      ),
                    if (_mensaje != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _mensaje!,
                        textAlign: TextAlign.center,
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _ocupado
                          ? null
                          : () => _ejecutar(() async {
                        await _sesion.salir();
                        _ir('/login');
                      }),
                      child: const Text('Cerrar sesión'),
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
}

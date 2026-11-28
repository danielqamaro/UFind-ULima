import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:ufind/services/validadores.dart';
import 'package:ufind/app/app_dependencies.dart';
import 'package:ufind/views/widgets/boton_tema.dart';

class RegistroScreen extends StatefulWidget {
  const RegistroScreen({super.key, required this.dependencias});
  final AppDependencies dependencias;
  @override
  State<RegistroScreen> createState() => _RegistroScreenState();
}

class _RegistroScreenState extends State<RegistroScreen> {
  final _form = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _carrera = TextEditingController();
  final _password = TextEditingController();
  final _confirmacion = TextEditingController();
  bool _ocultar = true;
  bool _guardando = false;

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    _carrera.dispose();
    _password.dispose();
    _confirmacion.dispose();
    super.dispose();
  }

  Future<void> _crear() async {
    if (_guardando || !_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      await widget.dependencias.sesion.registrarCuenta(
        _correo.text, _password.text, _nombre.text,
        carrera: _carrera.text,
      );
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/acceso', (r) => false);
    } on FirebaseAuthException catch (error) {
      final mensaje = switch (error.code) {
        'email-already-in-use' => 'Ya existe una cuenta con ese correo.',
        'weak-password' => 'La contraseña es demasiado débil.',
        'invalid-email' => 'El correo electrónico no es válido.',
        'network-request-failed' => 'Comprueba tu conexión a internet.',
        'too-many-requests' => 'Demasiados intentos. Intenta más tarde.',
        _ => 'No se pudo crear la cuenta.',
      };
      _mostrarError(mensaje);
    } catch (_) {
      _mostrarError('No se pudo crear la cuenta.');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  void _mostrarError(String mensaje) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Crear cuenta'),
      actions: [BotonTema(tema: widget.dependencias.tema), const SizedBox(width: 14)],
    ),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.person_add_alt_1_rounded, size: 66,
                    color: Theme.of(context).colorScheme.primary),
                  const SizedBox(height: 12),
                  Text('Únete a UFind', style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 8),
                  Text('Crea tu perfil para identificar tus solicitudes.',
                    style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _nombre,
                    enabled: !_guardando,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Nombre completo *',
                      prefixIcon: Icon(Icons.badge_outlined)),
                    maxLength: 150,
                    validator: (v) => (v?.trim().length ?? 0) < 3 ? 'Escribe tu nombre completo' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _correo,
                    enabled: !_guardando,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Correo institucional *',
                      hintText: 'usuario@aloe.ulima.edu.pe', prefixIcon: Icon(Icons.alternate_email_rounded)),
                    validator: (v) => Validadores.esCorreoInstitucional(v?.trim() ?? '')
                        ? null : 'Usa un correo @aloe.ulima.edu.pe',
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _carrera,
                    maxLength: 150,
                    enabled: !_guardando,
                    decoration: const InputDecoration(labelText: 'Carrera (opcional)',
                      prefixIcon: Icon(Icons.school_outlined)),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _password,
                    enabled: !_guardando,
                    obscureText: _ocultar,
                    decoration: InputDecoration(
                      labelText: 'Contraseña *',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _ocultar = !_ocultar),
                        tooltip: _ocultar ? 'Mostrar contraseña' : 'Ocultar contraseña',
                        icon: Icon(_ocultar ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      ),
                    ),
                    validator: (v) => (v?.length ?? 0) < 6 ? 'Mínimo 6 caracteres' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _confirmacion,
                    enabled: !_guardando,
                    obscureText: _ocultar,
                    decoration: const InputDecoration(labelText: 'Confirmar contraseña *',
                      prefixIcon: Icon(Icons.verified_user_outlined)),
                    validator: (v) => v != _password.text ? 'Las contraseñas no coinciden' : null,
                  ),
                  const SizedBox(height: 22),
                  FilledButton.icon(
                    onPressed: _guardando ? null : _crear,
                    icon: _guardando
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.check_circle_outline_rounded),
                    label: Text(_guardando ? 'Guardando...' : 'Crear perfil y continuar'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _guardando ? null : () => Navigator.pop(context),
                    child: const Text('Ya tengo una cuenta: volver al inicio'),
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

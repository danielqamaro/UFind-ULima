import 'package:flutter/material.dart';
import 'package:ufind/views/auth/bienvenida.dart';
import 'package:ufind/views/auth/login.dart';
import 'package:ufind/views/auth/registro.dart';
import 'package:ufind/views/auth/acceso.dart';
import 'package:ufind/views/alumno/alumno_inicio.dart';
import 'package:ufind/views/admin/admin_inicio.dart';
import 'app_dependencies.dart';

class AppRoutes {
  AppRoutes._();
  static const inicial = '/sesion';

  static Map<String, WidgetBuilder> crear(AppDependencies d) => {
    '/sesion': (_) => AccesoScreen(dependencias: d, restaurar: true),
    '/bienvenida': (_) => const BienvenidaScreen(),
    '/login': (_) => LoginScreen(dependencias: d),
    '/registro': (_) => RegistroScreen(dependencias: d),
    '/acceso': (_) => AccesoScreen(dependencias: d),
    '/inicio': (_) => _RutaProtegida(dependencias: d, administrador: false,
      contenido: (_) => AlumnoInicio(viewModel: d.publicaciones, dependencias: d)),
    '/admin': (_) => _RutaProtegida(dependencias: d, administrador: true,
      contenido: (_) => AdminInicio(viewModel: d.publicaciones, dependencias: d)),
  };
}

class _RutaProtegida extends StatelessWidget {
  const _RutaProtegida({required this.dependencias, required this.administrador, required this.contenido});
  final AppDependencies dependencias;
  final bool administrador;
  final WidgetBuilder contenido;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: dependencias.sesion,
    builder: (context, _) {
      final s = dependencias.sesion;
      final permitido = administrador ? s.esAdministrador : s.esEstudiante;
      if (permitido) return contenido(context);
      final destino = s.accesoListo ? (s.esAdministrador ? '/admin' : '/inicio') :
          (s.correo == null ? '/login' : '/acceso');
      return Scaffold(
        appBar: AppBar(title: const Text('Acceso restringido')),
        body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('No tienes permiso para acceder a esta pantalla.', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: () => Navigator.pushNamedAndRemoveUntil(context, destino, (_) => false),
              child: const Text('Continuar')),
          ],
        ))),
      );
    },
  );
}

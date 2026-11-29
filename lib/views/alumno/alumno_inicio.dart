import 'package:flutter/material.dart';
import 'package:ufind/app/app_dependencies.dart';

import 'package:ufind/views/alumno/alumno_home.dart';
import 'package:ufind/views/alumno/mapa_campus.dart';
import 'package:ufind/views/alumno/alumno_perfil.dart';
import 'package:ufind/views/alumno/alumno_solicitudes.dart';
import 'package:ufind/views/alumno/lista_objetos.dart';
import 'package:ufind/views/alumno/catalogo_remoto.dart';
import 'package:ufind/repositories/firestore/repositorios_firestore.dart';
import 'package:ufind/services/firestore/firestore_base.dart';
import 'package:ufind/viewmodels/catalogo_remoto_viewmodel.dart';
import 'package:ufind/viewmodels/publicaciones_viewmodel.dart';

class AlumnoInicio extends StatefulWidget {
  final PublicacionesViewModel viewModel;
  final AppDependencies dependencias;
  const AlumnoInicio({
    super.key,
    required this.viewModel,
    required this.dependencias,
  });
  @override
  State<AlumnoInicio> createState() => _AlumnoInicioState();
}

class _AlumnoInicioState extends State<AlumnoInicio> {
  int _indice = 0;
  CatalogoRemotoViewModel? _catalogo;
  String? _catalogoUid;

  void _sincronizarCatalogo() {
    final sesion = widget.dependencias.sesion;
    if (sesion.accesoReal && sesion.uid != null) {
      if (_catalogo != null && _catalogoUid == sesion.uid) return;
      _catalogo?.dispose();
      _catalogoUid = sesion.uid;
      _catalogo = CatalogoRemotoViewModel(
        FirebasePublicacionesRepository(FirestoreBase()),
      );
    } else {
      _catalogo?.dispose();
      _catalogo = null;
      _catalogoUid = null;
    }
  }

  @override
  void initState() {
    super.initState();
    _sincronizarCatalogo();
  }

  @override
  void didUpdateWidget(covariant AlumnoInicio oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sincronizarCatalogo();
  }

  @override
  void dispose() {
    _catalogo?.dispose();
    super.dispose();
  }

  void _irA(int i) => setState(() => _indice = i);

  @override
  Widget build(BuildContext context) {
    final paginas = [
      AlumnoHome(
        viewModel: widget.viewModel,
        catalogo: _catalogo,
        cambiarPagina: _irA,
        dependencias: widget.dependencias,
      ),
      if (widget.dependencias.sesion.accesoReal)
        CatalogoRemoto(viewModel: _catalogo!)
      else
        ListaObjetosScreen(
          viewModel: widget.viewModel,
          dependencias: widget.dependencias,
        ),
      const ProximamenteScreen(
        titulo: 'Mapa del campus',
        descripcion:
            'Próximamente podrás consultar las ubicaciones del campus.',
      ),
      ListaObjetosScreen(
        viewModel: widget.viewModel,
        dependencias: widget.dependencias,
      ),
      MapaCampusScreen(dependencias: widget.dependencias),
      AlumnoSolicitudes(dependencias: widget.dependencias),
      AlumnoPerfil(dependencias: widget.dependencias),
    ];
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          IndexedStack(index: _indice, children: paginas),
          Positioned(
            left: 0,
            right: 0,
            bottom: 2,
            child: IgnorePointer(
              child: Row(
                children: [
                  const Spacer(flex: 4),
                  Expanded(
                    child: Image.asset(
                      'gif/ulises-animado.gif',
                      height: 82,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indice,
        onDestinationSelected: _irA,
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_rounded),
            label: 'Objetos',
          ),
          NavigationDestination(icon: Icon(Icons.map_outlined), label: 'Mapa'),
          NavigationDestination(
            icon: Icon(Icons.mark_email_unread_outlined),
            selectedIcon: Icon(Icons.mark_email_read_rounded),
            label: 'Solicitudes',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

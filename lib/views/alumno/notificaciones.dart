import 'dart:async';

import 'package:flutter/material.dart';

import 'package:ufind/app/app_dependencies.dart';
import 'package:ufind/models/firestore/modelos_firestore.dart';
import 'package:ufind/repositories/firestore/contratos_firestore.dart';

class CampanaNotificaciones extends StatefulWidget {
  const CampanaNotificaciones({super.key, required this.dependencias});

  final AppDependencies dependencias;

  @override
  State<CampanaNotificaciones> createState() => _CampanaNotificacionesState();
}

class _CampanaNotificacionesState extends State<CampanaNotificaciones> {
  String? _uidRemoto;
  Stream<List<SolicitudFirestore>>? _flujoRemoto;

  AppDependencies get dependencias => widget.dependencias;

  @override
  void initState() {
    super.initState();
    _prepararFlujo();
    dependencias.sesion.addListener(_alCambiarSesion);
  }

  void _prepararFlujo() {
    final sesion = dependencias.sesion;
    final uid = sesion.accesoReal ? sesion.uid : null;

    if (uid == _uidRemoto) return;

    _uidRemoto = uid;
    _flujoRemoto = null;

    if (uid != null) {
      final remoto = dependencias.crearRepositorioSolicitudesRemotas();

      _flujoRemoto = remoto?.observarPropias();
    }
  }

  void _alCambiarSesion() {
    if (!mounted) return;

    setState(() {
      _prepararFlujo();
    });
  }

  @override
  void didUpdateWidget(covariant CampanaNotificaciones oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!identical(oldWidget.dependencias, widget.dependencias)) {
      oldWidget.dependencias.sesion.removeListener(_alCambiarSesion);

      _uidRemoto = null;
      _flujoRemoto = null;

      dependencias.sesion.addListener(_alCambiarSesion);
      _prepararFlujo();
    }
  }

  @override
  void dispose() {
    dependencias.sesion.removeListener(_alCambiarSesion);
    super.dispose();
  }

  Future<void> _abrirDemo(BuildContext context, String correo) async {
    final solicitudes = dependencias.solicitudes;

    final pendientes = solicitudes
        .notificaciones(correo)
        .where((s) => !s.notificacionLeida)
        .map((s) => s.id)
        .toSet();

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            NotificacionesScreen(dependencias: dependencias, correo: correo),
      ),
    );

    try {
      await solicitudes.marcarNotificacionesLeidas(correo, pendientes);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo marcar las notificaciones como leídas.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sesion = dependencias.sesion;
    final correo = sesion.correo;

    if (correo == null) {
      return const SizedBox.shrink();
    }

    if (sesion.accesoReal) {
      final uid = sesion.uid;
      final flujo = _flujoRemoto;

      if (uid == null || flujo == null || uid != _uidRemoto) {
        return const SizedBox.shrink();
      }

      return StreamBuilder<List<SolicitudFirestore>>(
        key: ValueKey(uid),
        stream: flujo,
        builder: (context, snapshot) {
          if (!sesion.accesoReal || sesion.uid != uid) {
            return const SizedBox.shrink();
          }

          if (snapshot.hasError) {
            return const IconButton(
              tooltip: 'No se pudieron cargar las notificaciones',
              onPressed: null,
              icon: Icon(Icons.notifications_off_outlined),
            );
          }

          final solicitudes = snapshot.data ?? <SolicitudFirestore>[];

          final nuevas = solicitudes.where((solicitud) {
            final resuelta =
                solicitud.estado == 'Aprobada' ||
                solicitud.estado == 'Rechazada';

            return resuelta && !solicitud.notificacionLeida;
          }).length;

          return IconButton(
            tooltip: nuevas == 0
                ? 'Notificaciones'
                : 'Notificaciones ($nuevas nuevas)',
            onPressed: () {
              if (!sesion.accesoReal || sesion.uid != uid) {
                return;
              }

              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => NotificacionesScreen(
                    dependencias: dependencias,
                    correo: correo,
                  ),
                ),
              );
            },
            icon: Badge.count(
              count: nuevas,
              isLabelVisible: nuevas > 0,
              child: const Icon(Icons.notifications_outlined),
            ),
          );
        },
      );
    }

    return ListenableBuilder(
      listenable: dependencias.solicitudes,
      builder: (context, _) {
        final nuevas = dependencias.solicitudes
            .notificaciones(correo)
            .where((s) => !s.notificacionLeida)
            .length;

        return IconButton(
          tooltip: nuevas == 0
              ? 'Notificaciones'
              : 'Notificaciones ($nuevas nuevas)',
          onPressed: () => _abrirDemo(context, correo),
          icon: Badge.count(
            count: nuevas,
            isLabelVisible: nuevas > 0,
            child: const Icon(Icons.notifications_outlined),
          ),
        );
      },
    );
  }
}

class NotificacionesScreen extends StatefulWidget {
  const NotificacionesScreen({
    super.key,
    required this.dependencias,
    required this.correo,
  });

  final AppDependencies dependencias;
  final String correo;

  @override
  State<NotificacionesScreen> createState() => _NotificacionesScreenState();
}

class _NotificacionesScreenState extends State<NotificacionesScreen> {
  String? _uidInicial;
  bool _sesionRealInicial = false;

  SolicitudesRemotas? _repositorioRemoto;
  Stream<List<SolicitudFirestore>>? _flujoRemoto;

  AppDependencies get dependencias => widget.dependencias;

  @override
  void initState() {
    super.initState();
    _inicializarSesion();
    dependencias.sesion.addListener(_alCambiarSesion);
  }

  void _inicializarSesion() {
    final sesion = dependencias.sesion;

    _sesionRealInicial = sesion.accesoReal;
    _uidInicial = _sesionRealInicial ? sesion.uid : null;

    _repositorioRemoto = null;
    _flujoRemoto = null;

    if (_sesionRealInicial && _uidInicial != null) {
      _repositorioRemoto = dependencias.crearRepositorioSolicitudesRemotas();

      _flujoRemoto = _repositorioRemoto?.observarPropias();
    }
  }

  void _alCambiarSesion() {
    if (!mounted) return;

    final sesion = dependencias.sesion;

    setState(() {
      if (_sesionRealInicial &&
          (!sesion.accesoReal || sesion.uid != _uidInicial)) {
        _flujoRemoto = null;
        _repositorioRemoto = null;
      }
    });
  }

  @override
  void didUpdateWidget(covariant NotificacionesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!identical(oldWidget.dependencias, widget.dependencias)) {
      oldWidget.dependencias.sesion.removeListener(_alCambiarSesion);

      _inicializarSesion();
      dependencias.sesion.addListener(_alCambiarSesion);
    }
  }

  @override
  void dispose() {
    dependencias.sesion.removeListener(_alCambiarSesion);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sesion = dependencias.sesion;

    if (_sesionRealInicial) {
      final uid = _uidInicial;
      final remoto = _repositorioRemoto;
      final flujo = _flujoRemoto;

      if (!sesion.accesoReal ||
          sesion.uid != uid ||
          uid == null ||
          remoto == null ||
          flujo == null) {
        return Scaffold(
          appBar: AppBar(title: const Text('Notificaciones')),
          body: const Center(child: Text('La sesión ha finalizado.')),
        );
      }

      return Scaffold(
        appBar: AppBar(title: const Text('Notificaciones')),
        body: SafeArea(
          child: StreamBuilder<List<SolicitudFirestore>>(
            stream: flujo,
            builder: (context, snapshot) {
              if (!sesion.accesoReal || sesion.uid != uid) {
                return const Center(child: Text('La sesión ha finalizado.'));
              }

              if (snapshot.hasError) {
                return const Center(
                  child: Text('No se pudieron cargar las notificaciones.'),
                );
              }

              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final datos = snapshot.data!
                  .where(
                    (s) => s.estado == 'Aprobada' || s.estado == 'Rechazada',
                  )
                  .toList();

              if (datos.isEmpty) {
                return const Center(
                  child: Text('Todavía no tienes notificaciones.'),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: datos.length,
                itemBuilder: (context, index) {
                  final solicitud = datos[index];
                  final aprobada = solicitud.estado == 'Aprobada';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: Icon(
                        aprobada
                            ? Icons.check_circle_outline
                            : Icons.cancel_outlined,
                        color: aprobada
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.error,
                      ),
                      title: Text(
                        aprobada ? 'Solicitud aprobada' : 'Solicitud rechazada',
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(solicitud.objetoNombre),
                            if (aprobada)
                              const Text(
                                'Acércate a Administración para coordinar el recojo.',
                              ),
                            if (!aprobada && solicitud.motivoRechazo.isNotEmpty)
                              Text('Motivo: ${solicitud.motivoRechazo}'),
                            if (solicitud.fechaResolucion != null)
                              Text(
                                MaterialLocalizations.of(
                                  context,
                                ).formatShortDate(solicitud.fechaResolucion!),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      trailing: solicitud.notificacionLeida
                          ? null
                          : const Icon(Icons.circle, size: 10),
                      onTap: solicitud.notificacionLeida
                          ? null
                          : () async {
                              if (!sesion.accesoReal || sesion.uid != uid) {
                                return;
                              }

                              try {
                                await remoto.marcarLeida(solicitud.id);
                              } catch (_) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'No se pudo marcar como leída.',
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                    ),
                  );
                },
              );
            },
          ),
        ),
      );
    }

    if (sesion.accesoReal || sesion.correo != widget.correo) {
      return Scaffold(
        appBar: AppBar(title: const Text('Notificaciones')),
        body: const Center(child: Text('La sesión ha finalizado.')),
      );
    }

    final solicitudes = dependencias.solicitudes;

    return Scaffold(
      appBar: AppBar(title: const Text('Notificaciones')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: solicitudes,
          builder: (context, _) {
            final datos = solicitudes.notificaciones(widget.correo);

            if (datos.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.notifications_none,
                        size: 60,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Todavía no tienes notificaciones.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: datos.length,
              itemBuilder: (context, index) {
                final solicitud = datos[index];
                final aprobada = solicitud.estado == 'Aprobada';

                final fecha = MaterialLocalizations.of(
                  context,
                ).formatShortDate(solicitud.fechaResolucion ?? solicitud.fecha);

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: Icon(
                      aprobada
                          ? Icons.check_circle_outline
                          : Icons.cancel_outlined,
                      color: aprobada
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.error,
                    ),
                    title: Text(
                      aprobada ? 'Solicitud aprobada' : 'Solicitud rechazada',
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(solicitud.objetoNombre),
                          if (aprobada)
                            const Text(
                              'Acércate a Administración para coordinar el recojo.',
                            ),
                          if (!aprobada && solicitud.motivoRechazo.isNotEmpty)
                            Text('Motivo: ${solicitud.motivoRechazo}'),
                          Text(
                            fecha,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

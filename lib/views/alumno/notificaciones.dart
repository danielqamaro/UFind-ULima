import 'package:flutter/material.dart';

import 'package:ufind/app/app_dependencies.dart';
import 'package:ufind/models/firestore/modelos_firestore.dart';

class CampanaNotificaciones extends StatelessWidget {
  const CampanaNotificaciones({super.key, required this.dependencias});

  final AppDependencies dependencias;

  Future<void> _abrir(BuildContext context, String correo) async {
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
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      dependencias.solicitudes,
      dependencias.sesion,
    ]),
    builder: (context, _) {
      final correo = dependencias.sesion.correo;
      if (correo == null) return const SizedBox.shrink();
      if (dependencias.sesion.accesoReal) {
        final uid = dependencias.sesion.uid;
        final remoto = dependencias.crearRepositorioSolicitudesRemotas();

        if (uid == null || remoto == null) {
          return const SizedBox.shrink();
        }

        return StreamBuilder<List<SolicitudFirestore>>(
          key: ValueKey(uid),
          stream: remoto.observarPropias(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Icon(Icons.notifications_off_outlined);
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
                if (!dependencias.sesion.accesoReal ||
                    dependencias.sesion.uid != uid) {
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
      final nuevas = dependencias.solicitudes
          .notificaciones(correo)
          .where((s) => !s.notificacionLeida)
          .length;
      return IconButton(
        tooltip: nuevas == 0
            ? 'Notificaciones'
            : 'Notificaciones ($nuevas nuevas)',
        onPressed: () => _abrir(context, correo),
        icon: Badge.count(
          count: nuevas,
          isLabelVisible: nuevas > 0,
          child: const Icon(Icons.notifications_outlined),
        ),
      );
    },
  );
}

class NotificacionesScreen extends StatelessWidget {
  const NotificacionesScreen({
    super.key,
    required this.dependencias,
    required this.correo,
  });

  final AppDependencies dependencias;
  final String correo;

  @override
  Widget build(BuildContext context) {
    if (dependencias.sesion.accesoReal) {
      final uid = dependencias.sesion.uid;
      final remoto = dependencias.crearRepositorioSolicitudesRemotas();

      if (uid == null || remoto == null) {
        return const Scaffold(
          body: Center(child: Text('No hay una sesión activa.')),
        );
      }

      return Scaffold(
        appBar: AppBar(title: const Text('Notificaciones')),
        body: StreamBuilder<List<SolicitudFirestore>>(
          stream: remoto.observarPropias(),
          builder: (context, snapshot) {
            if (!dependencias.sesion.accesoReal ||
                dependencias.sesion.uid != uid) {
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
                .where((s) => s.estado == 'Aprobada' || s.estado == 'Rechazada')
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
                    ),
                    title: Text(
                      aprobada ? 'Solicitud aprobada' : 'Solicitud rechazada',
                    ),
                    subtitle: Text(solicitud.objetoNombre),
                    trailing: solicitud.notificacionLeida
                        ? null
                        : const Icon(Icons.circle, size: 10),
                    onTap: solicitud.notificacionLeida
                        ? null
                        : () async {
                            if (dependencias.sesion.uid != uid ||
                                !dependencias.sesion.accesoReal) {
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
      );
    }

    final solicitudes = dependencias.solicitudes;
    return Scaffold(
      appBar: AppBar(title: const Text('Notificaciones')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: solicitudes,
          builder: (context, _) {
            final datos = solicitudes.notificaciones(correo);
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

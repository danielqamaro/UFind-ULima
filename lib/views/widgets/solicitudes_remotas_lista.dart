import 'package:flutter/material.dart';
import 'package:ufind/app/app_dependencies.dart';
import 'package:ufind/models/firestore/modelos_firestore.dart';

import 'foto_objeto.dart';

/// Conserva el stream durante reconstrucciones y lo descarta al salir.
class SolicitudesRemotasLista extends StatefulWidget {
  const SolicitudesRemotasLista({
    super.key,
    required this.dependencias,
    this.admin = false,
  });
  final AppDependencies dependencias;
  final bool admin;
  @override
  State<SolicitudesRemotasLista> createState() =>
      _SolicitudesRemotasListaState();
}

class _SolicitudesRemotasListaState extends State<SolicitudesRemotasLista> {
  late final _repo = widget.dependencias.crearRepositorioSolicitudesRemotas()!;
  late final _stream = widget.admin
      ? _repo.observarTodas()
      : _repo.observarPropias();
  bool _guardando = false;

  Future<void> _resolver(SolicitudFirestore solicitud, bool aprobar) async {
    String motivo = '';
    if (!aprobar) {
      var texto = '';
      final valor = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Motivo del rechazo'),
          content: TextField(
            onChanged: (valor) => texto = valor,
            maxLength: 1000,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                if (texto.trim().isNotEmpty) {
                  Navigator.pop(context, texto.trim());
                }
              },
              child: const Text('Rechazar'),
            ),
          ],
        ),
      );
      if (valor == null || !mounted) return;
      motivo = valor;
    }
    setState(() => _guardando = true);
    try {
      await _repo.resolver(solicitud.id, aprobar: aprobar, motivo: motivo);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No se pudo resolver. El objeto o la solicitud pudo cambiar.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<SolicitudFirestore>>(
    stream: _stream,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Center(
          child: Text(
            'No se pudieron cargar las solicitudes. Vuelve a abrir esta pantalla.',
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final lista = snapshot.data!;
      if (lista.isEmpty) {
        return const Center(child: Text('Todavía no hay solicitudes.'));
      }
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final s in lista)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.objetoNombre,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Chip(label: Text(s.estado)),
                    if (widget.admin)
                      Text(
                        '${s.nombreSolicitante} · ${s.correo}\n${s.telefono}',
                      ),
                    Text(s.descripcion),
                    if (s.fotoEvidencia.isNotEmpty)
                      FotoObjeto(
                        ruta: s.fotoEvidencia,
                        alto: 200,
                        ajuste: BoxFit.contain,
                      ),
                    if (s.motivoRechazo.isNotEmpty)
                      Text('Motivo: ${s.motivoRechazo}'),
                    if (widget.admin && s.estado == 'Pendiente')
                      Wrap(
                        spacing: 12,
                        children: [
                          FilledButton(
                            onPressed: _guardando
                                ? null
                                : () => _resolver(s, true),
                            child: const Text('Aprobar'),
                          ),
                          OutlinedButton(
                            onPressed: _guardando
                                ? null
                                : () => _resolver(s, false),
                            child: const Text('Rechazar'),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

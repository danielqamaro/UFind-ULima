import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ufind/models/firestore/modelos_firestore.dart';
import 'package:ufind/repositories/firestore/contratos_firestore.dart';

/// Una sola suscripción por sesión real, compartida entre Inicio y Objetos.
class CatalogoRemotoViewModel extends ChangeNotifier {
  CatalogoRemotoViewModel(PublicacionesRemotas repositorio) {
    _suscripcion = repositorio.observar().listen(
      (datos) {
        _publicaciones = List.of(datos)
          ..sort((a, b) => b.fecha.compareTo(a.fecha));
        _cargando = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object error) {
        _cargando = false;
        _error = error;
        notifyListeners();
      },
    );
  }

  late final StreamSubscription<List<PublicacionFirestore>> _suscripcion;
  List<PublicacionFirestore> _publicaciones = [];
  bool _cargando = true;
  Object? _error;

  bool get cargando => _cargando;
  Object? get error => _error;

  List<PublicacionFirestore> recientes() =>
      _publicaciones.take(3).toList(growable: false);

  List<PublicacionFirestore> filtrar({
    String busqueda = '',
    String categoria = 'Todas',
    DateTimeRange? fechas,
  }) {
    final texto = busqueda.trim().toLowerCase();
    return _publicaciones
        .where((item) {
          final fecha = DateUtils.dateOnly(item.fecha);
          return item.nombre.toLowerCase().contains(texto) &&
              (categoria == 'Todas' || item.categoria == categoria) &&
              (fechas == null ||
                  (!fecha.isBefore(DateUtils.dateOnly(fechas.start)) &&
                      !fecha.isAfter(DateUtils.dateOnly(fechas.end))));
        })
        .toList(growable: false);
  }

  @override
  void dispose() {
    unawaited(_suscripcion.cancel());
    super.dispose();
  }
}

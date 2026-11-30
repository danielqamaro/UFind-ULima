import 'dart:io';

import 'package:flutter/material.dart';

import 'foto_storage.dart';
import 'foto_firestore.dart';

/// Presenta fotos de assets y fotos capturadas localmente de manera uniforme.
class FotoObjeto extends StatelessWidget {
  final String ruta;
  final double alto;
  final BoxFit ajuste;
  final IconData reemplazo;
  const FotoObjeto({
    super.key,
    required this.ruta,
    this.alto = 210,
    this.ajuste = BoxFit.cover,
    this.reemplazo = Icons.inventory_2_rounded,
  });

  @override
  Widget build(BuildContext context) {
    Widget foto;
    if (ruta.startsWith('firestore://')) {
      foto = FotoFirestore(
        ruta: ruta,
        fallback: _fallback(context),
        fit: ajuste,
      );
    } else if (ruta.startsWith('https://')) {
      foto = Image.network(
        ruta,
        fit: ajuste,
        width: double.infinity,
        height: alto,
        errorBuilder: (_, _, _) => _fallback(context),
      );
    } else if (ruta.startsWith('file:')) {
      foto = Image.file(
        File(ruta.substring(5)),
        fit: ajuste,
        width: double.infinity,
        height: alto,
        errorBuilder: (_, _, _) => _fallback(context),
      );
    } else if (ruta.startsWith('gs://')) {
      foto = FotoStorage(ruta: ruta, fallback: _fallback(context), fit: ajuste);
    } else if (ruta.startsWith('https://')) {
      foto = Image.network(
        ruta,
        fit: ajuste,
        width: double.infinity,
        height: alto,
        errorBuilder: (_, _, _) => _fallback(context),
      );
    } else if (ruta.trim().isNotEmpty) {
      foto = Image.asset(
        'assets/$ruta',
        fit: ajuste,
        width: double.infinity,
        height: alto,
        errorBuilder: (_, _, _) => _fallback(context),
      );
    } else {
      foto = _fallback(context);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(height: alto, width: double.infinity, child: foto),
    );
  }

  Widget _fallback(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: [
          Theme.of(context).colorScheme.primary.withValues(alpha: 0.24),
          Theme.of(context).colorScheme.primary.withValues(alpha: 0.07),
        ],
      ),
    ),
    child: Center(
      child: Icon(
        reemplazo,
        size: 86,
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
  );
}

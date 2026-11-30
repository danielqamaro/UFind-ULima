import 'dart:io';

import 'package:flutter/material.dart';

import 'foto_firestore.dart';

class FotoPerfil extends StatelessWidget {
  const FotoPerfil({
    super.key,
    required this.ruta,
    this.radio = 50,
    this.permitirLocal = true,
  });
  final String ruta;
  final double radio;
  final bool permitirLocal;

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;
    Widget respaldo() => ColoredBox(
      color: colores.primary.withValues(alpha: 0.13),
      child: Center(
        child: Icon(
          Icons.person_rounded,
          size: radio * 1.05,
          color: colores.primary,
        ),
      ),
    );

    return ClipOval(
      child: SizedBox(
        width: radio * 2,
        height: radio * 2,
        child: ruta.startsWith('firestore://')
            ? FotoFirestore(ruta: ruta, fallback: respaldo())
            : ruta.startsWith('https://') &&
                  Uri.tryParse(ruta)?.host.isNotEmpty == true
            ? Image.network(
                ruta,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => respaldo(),
              )
            : permitirLocal && ruta.startsWith('file:')
            ? Image.file(
                File(ruta.substring(5)),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => respaldo(),
              )
            : respaldo(),
      ),
    );
  }
}

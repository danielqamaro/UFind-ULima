import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';

/// Descarga autenticada: una URL pública de descarga eludiría las reglas.
class FotoStorage extends StatefulWidget {
  const FotoStorage({
    super.key,
    required this.ruta,
    required this.fallback,
    this.fit = BoxFit.cover,
  });
  final String ruta;
  final Widget fallback;
  final BoxFit fit;

  @override
  State<FotoStorage> createState() => _FotoStorageState();
}

class _FotoStorageState extends State<FotoStorage> {
  late Future<Uint8List?> _datos = _cargar();

  Future<Uint8List?> _cargar() =>
      FirebaseStorage.instance.refFromURL(widget.ruta).getData(5 * 1024 * 1024);

  @override
  void didUpdateWidget(covariant FotoStorage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ruta != widget.ruta) _datos = _cargar();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _datos,
    builder: (context, snapshot) {
      if (!snapshot.hasData) return widget.fallback;
      return Image.memory(
        snapshot.data!,
        fit: widget.fit,
        errorBuilder: (_, _, _) => widget.fallback,
      );
    },
  );
}

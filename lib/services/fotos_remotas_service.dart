import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

/// Imágenes pequeñas en Firestore; no necesita Storage ni facturación.
class FotosRemotasService {
  static const maxBytes = 200 * 1024;
  static const prefijo = 'firestore://';
  static bool esReferencia(String ruta) =>
      RegExp(r'^firestore://fotos_(publicaciones|perfiles|evidencias)/[^/]+$')
          .hasMatch(ruta);
  static String referencia(String coleccion, String id) =>
      '$prefijo$coleccion/$id';

  /// Recodifica el formato original a PNG y reduce hasta cumplir el límite.
  /// No confía en la extensión del archivo ni almacena sus metadatos originales.
  static Future<Uint8List> comprimir(Uint8List original) async {
    if (original.isEmpty || original.length > 20 * 1024 * 1024) {
      throw ArgumentError('La foto debe ocupar entre 1 byte y 20 MB.');
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(original);
    ui.ImageDescriptor? descriptor;
    try {
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      var lado = 1024;
      while (lado >= 64) {
        final escala = math.min(
          1.0,
          lado / math.max(descriptor.width, descriptor.height),
        );
        final codec = await descriptor.instantiateCodec(
          targetWidth: math.max(1, (descriptor.width * escala).round()),
          targetHeight: math.max(1, (descriptor.height * escala).round()),
        );
        try {
          final frame = await codec.getNextFrame();
          try {
            final datos = await frame.image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            if (datos != null && datos.lengthInBytes <= maxBytes) {
              return datos.buffer.asUint8List(
                datos.offsetInBytes,
                datos.lengthInBytes,
              );
            }
          } finally {
            frame.image.dispose();
          }
        } finally {
          codec.dispose();
        }
        lado = (lado * 0.75).floor();
      }
      throw ArgumentError(
        'No se pudo reducir la foto. Selecciona otra imagen.',
      );
    } finally {
      descriptor?.dispose();
      buffer.dispose();
    }
  }

  static Future<Map<String, dynamic>?> preparar(String ruta) async {
    if (!ruta.startsWith('file:')) return null;
    final bytes = await comprimir(await XFile(ruta.substring(5)).readAsBytes());
    return {'datos': Blob(bytes), 'tipo': 'image/png'};
  }
}

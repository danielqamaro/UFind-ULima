import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

/// Devuelve rutas gs:// para que las descargas respeten las reglas de Storage.
class FotosRemotasService {
  FotosRemotasService({FirebaseStorage? storage, FirebaseAuth? auth})
    : _storage = storage ?? FirebaseStorage.instance,
      _auth = auth ?? FirebaseAuth.instance;

  final FirebaseStorage _storage;
  final FirebaseAuth _auth;
  static const int maxBytes = 5 * 1024 * 1024;

  Future<String> subirPublicacion(XFile imagen) =>
      _subir(imagen, 'publicaciones/${_uid()}');

  Future<String> subirPerfil(XFile imagen) =>
      _subir(imagen, 'perfiles/${_uid()}');

  Future<String> subirEvidencia(XFile imagen) =>
      _subir(imagen, 'evidencias/${_uid()}');

  String _uid() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Inicia sesión para subir fotografías.');
    return uid;
  }

  Future<String> _subir(XFile imagen, String carpeta) async {
    final extension = imagen.name.toLowerCase().split('.').last;
    const tipos = {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'webp': 'image/webp',
    };
    final tipo = tipos[extension];
    if (tipo == null) throw ArgumentError('Usa una imagen JPG, PNG o WebP.');
    final archivo = File(imagen.path);
    final tamano = await archivo.length();
    if (tamano == 0 || tamano > maxBytes) {
      throw ArgumentError('La imagen debe ocupar entre 1 byte y 5 MB.');
    }
    final nombre = '${DateTime.now().microsecondsSinceEpoch}.$extension';
    final referencia = _storage.ref('$carpeta/$nombre');
    await referencia.putFile(archivo, SettableMetadata(contentType: tipo));
    return 'gs://${referencia.bucket}/${referencia.fullPath}';
  }
}

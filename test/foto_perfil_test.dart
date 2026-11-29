import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ufind/services/fotos_service.dart';

void main() {
  final servicio = FotosService(
    documentos: () => throw StateError('No debe copiar archivos rechazados'),
  );
  test('Foto de perfil rechaza extensión no admitida', () async {
    await expectLater(
      servicio.conservar(
        XFile.fromData(Uint8List(10), name: 'texto.txt'),
        perfil: true,
      ),
      throwsArgumentError,
    );
  });
  test('Foto de perfil rechaza archivo vacío o mayor a 5 MB', () async {
    await expectLater(
      servicio.conservar(
        XFile.fromData(Uint8List(0), name: 'vacio.jpg'),
        perfil: true,
      ),
      throwsArgumentError,
    );
    await expectLater(
      servicio.conservar(
        XFile.fromData(Uint8List(5 * 1024 * 1024 + 1), name: 'grande.png'),
        perfil: true,
      ),
      throwsArgumentError,
    );
  });
}

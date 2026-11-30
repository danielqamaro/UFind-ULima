import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:ufind/services/fotos_remotas_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Reduce una imagen detallada a 200 KB y conserva una imagen válida',
    () async {
      final random = Random(7);
      final datos = Uint8List.fromList(
        List.generate(
          1024 * 1024 * 4,
          (i) => i % 4 == 3 ? 255 : random.nextInt(256),
        ),
      );
      final buffer = await ui.ImmutableBuffer.fromUint8List(datos);
      final descriptor = ui.ImageDescriptor.raw(
        buffer,
        width: 1024,
        height: 1024,
        pixelFormat: ui.PixelFormat.rgba8888,
      );
      final codec = await descriptor.instantiateCodec();
      final frame = await codec.getNextFrame();
      final original = (await frame.image.toByteData(
        format: ui.ImageByteFormat.png,
      ))!;
      final comprimida = await FotosRemotasService.comprimir(
        original.buffer.asUint8List(),
      );
      expect(
        comprimida.length,
        lessThanOrEqualTo(FotosRemotasService.maxBytes),
      );
      final salida = await ui.instantiateImageCodec(comprimida);
      final imagen = await salida.getNextFrame();
      expect(imagen.image.width, lessThan(1024));
      expect(imagen.image.width, greaterThanOrEqualTo(64));
      imagen.image.dispose();
      salida.dispose();
      frame.image.dispose();
      codec.dispose();
      descriptor.dispose();
      buffer.dispose();
    },
  );
  test(
    'Rechaza archivos vacíos, excesivos y datos que no son imagen',
    () async {
      await expectLater(
        FotosRemotasService.comprimir(Uint8List(0)),
        throwsArgumentError,
      );
      await expectLater(
        FotosRemotasService.comprimir(Uint8List(21 * 1024 * 1024)),
        throwsArgumentError,
      );
      await expectLater(
        FotosRemotasService.comprimir(Uint8List.fromList([1, 2, 3])),
        throwsA(anything),
      );
    },
  );
  test(
    'Solo reconoce rutas de fotos válidas y conserva fotos remotas existentes',
    () async {
      expect(
        FotosRemotasService.esReferencia('firestore://fotos_perfiles/uid'),
        isTrue,
      );
      expect(
        FotosRemotasService.esReferencia('firestore://usuarios/uid'),
        isFalse,
      );
      expect(
        FotosRemotasService.esReferencia(
          'firestore://fotos_perfiles/uid/extra',
        ),
        isFalse,
      );
      expect(
        await FotosRemotasService.preparar('https://example.com/foto.png'),
        isNull,
      );
    },
  );
}

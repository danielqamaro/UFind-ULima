import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ufind/app/app_dependencies.dart';
import 'package:ufind/views/alumno/editar_perfil.dart';
import 'package:ufind/views/widgets/foto_perfil.dart';

void main() {
  testWidgets('Editor demo protege correo y guarda con navegación de vuelta', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final d = await AppDependencies.cargar();
    d.sesion.ingresarDemo('demo@aloe.ulima.edu.pe');
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => EditarPerfilScreen(dependencias: d),
                ),
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    final correo = tester
        .widgetList<TextField>(find.byType(TextField))
        .singleWhere((w) => w.controller!.text.contains('@'));
    expect(correo.readOnly, isTrue);
    await tester.enterText(
      find.byType(TextFormField).first,
      'Estudiante editado',
    );
    await tester.ensureVisible(find.text('Guardar cambios'));
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();
    expect(find.byType(EditarPerfilScreen), findsNothing);
    expect(d.sesion.nombre, 'Estudiante editado');
    expect(d.sesion.correo, 'demo@aloe.ulima.edu.pe');
    await tester.pumpWidget(const SizedBox());
    d.dispose();
  });

  testWidgets(
    'Avatar remoto no interpreta archivos locales o gs como imágenes compartidas',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: FotoPerfil(
            ruta: 'file:/otro-dispositivo.jpg',
            permitirLocal: false,
          ),
        ),
      );
      expect(find.byType(Image), findsNothing);
      expect(find.byIcon(Icons.person_rounded), findsOneWidget);
      await tester.pumpWidget(
        const MaterialApp(
          home: FotoPerfil(ruta: 'gs://bucket/foto.jpg', permitirLocal: false),
        ),
      );
      expect(find.byIcon(Icons.person_rounded), findsOneWidget);
    },
  );
}

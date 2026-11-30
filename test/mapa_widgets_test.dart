import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ufind/app/app_dependencies.dart';
import 'package:ufind/models/ubicacion_campus.dart';
import 'package:ufind/views/admin/seleccionar_ubicacion.dart';
import 'package:ufind/views/alumno/mapa_campus.dart';
import 'package:ufind/views/alumno/detalle_objeto.dart';
import 'package:ufind/views/alumno/mapa_detalle.dart';
import 'package:ufind/views/widgets/mapa_base.dart';

void main() {
  testWidgets('El selector destaca F1 y conserva un punto válido', (
    tester,
  ) async {
    final edificio = buscarUbicacionPorId('F1')!;
    const f1 = LatLng(-12.084290, -76.971231);
    const puntoCercano = LatLng(-12.084245, -76.971231);
    await tester.pumpWidget(
      MaterialApp(home: SeleccionarUbicacionScreen(edificio: edificio)),
    );

    MapaBase mapa() => tester.widget<MapaBase>(find.byType(MapaBase));
    expect(mapa().centroInicial, f1);
    expect(mapa().ubicacionSeleccionadaId, 'F1');
    expect(mapa().puntoSeleccionado, isNull);

    mapa().onMapaTap!(puntoCercano);
    await tester.pump();
    expect(mapa().puntoSeleccionado, puntoCercano);

    // Cerca del campus, pero fuera de las zonas de registro.
    mapa().onMapaTap!(const LatLng(-12.08360, -76.971231));
    await tester.pump();
    expect(find.textContaining('Elige un punto dentro'), findsOneWidget);
    expect(mapa().puntoSeleccionado, puntoCercano);
  });

  testWidgets('Marcadores fijos abren panel reactivo y detalle existente', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final d = await AppDependencies.cargar();
    d.sesion.ingresarDemo('demo@aloe.ulima.edu.pe');
    await tester.pumpWidget(
      MaterialApp(home: MapaCampusScreen(dependencias: d)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      tester.widget<MarkerLayer>(find.byType(MarkerLayer)).markers.length,
      obtenerUbicacionesVerificadas().length,
    );
    await tester.tap(find.text('A1'));
    await tester.pumpAndSettle();
    expect(find.text('Edificio A1'), findsOneWidget);
    expect(find.text('Mochila negra'), findsOneWidget);
    await tester.tap(find.text('Mochila negra'));
    await tester.pumpAndSettle();
    expect(find.byType(DetalleObjetoScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    d.publicaciones.eliminarPublicacion(2);
    await tester.pump();
    expect(
      find.text('No hay objetos registrados en esta ubicación'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
    d.dispose();
  });

  testWidgets('Búsqueda pendiente abre publicaciones sin marcador falso', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final d = await AppDependencies.cargar();
    d.sesion.ingresarDemo('demo@aloe.ulima.edu.pe');
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: MapaCampusScreen(dependencias: d),
      ),
    );
    await tester.pump();
    final mapa = tester.widget<MapaBase>(find.byType(MapaBase));
    final centro = mapa.mapController!.camera.center;
    await tester.enterText(find.byType(TextField), 'cafeteria principal');
    await tester.pump();
    await tester.tap(find.text('Cafetería principal'));
    await tester.pumpAndSettle();
    expect(find.text('Punto pendiente de verificación'), findsOneWidget);
    expect(mapa.mapController!.camera.center, centro);
    expect(
      tester.widget<MarkerLayer>(find.byType(MarkerLayer)).markers.length,
      obtenerUbicacionesVerificadas().length,
    );
    await tester.pumpWidget(const SizedBox());
    d.dispose();
  });

  testWidgets('Detalle pendiente conserva texto y no construye mapa', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final d = await AppDependencies.cargar();
    final objeto = d.publicaciones.obtenerPublicaciones().firstWhere(
      (p) => p.edificio == 'Cafetería principal',
    );
    await tester.pumpWidget(
      MaterialApp(home: MapaDetalleScreen(objeto: objeto)),
    );
    expect(find.byType(MapaBase), findsNothing);
    expect(
      find.textContaining('Ubicación pendiente de verificación.'),
      findsOneWidget,
    );
    expect(find.text('Referencia: ${objeto.referencia}'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    d.dispose();
  });

  testWidgets(
    'Búsqueda verificada centra mapa y panel vacío en pantalla pequeña',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      final d = await AppDependencies.cargar();
      d.sesion.ingresarDemo('demo@aloe.ulima.edu.pe');
      await tester.pumpWidget(
        MaterialApp(home: MapaCampusScreen(dependencias: d)),
      );
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'a2');
      await tester.pump();
      await tester.tap(find.text('Edificio A2'));
      await tester.pumpAndSettle();
      final mapa = tester.widget<MapaBase>(find.byType(MapaBase));
      expect(mapa.ubicacionSeleccionadaId, 'A2');
      expect(
        mapa.mapController!.camera.center.latitude,
        buscarUbicacion('A2')!.latitud,
      );
      expect(
        find.text('No hay objetos registrados en esta ubicación'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      d.dispose();
    },
  );
}

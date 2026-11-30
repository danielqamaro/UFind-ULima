import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ufind/models/firestore/modelos_firestore.dart';
import 'package:ufind/repositories/firestore/contratos_firestore.dart';
import 'package:ufind/viewmodels/catalogo_remoto_viewmodel.dart';
import 'package:ufind/views/alumno/catalogo_remoto.dart';
import 'package:ufind/views/widgets/objeto_card.dart';

class _RepositorioFalso implements PublicacionesRemotas {
  _RepositorioFalso(this.datos);
  final Stream<List<PublicacionFirestore>> datos;

  @override
  Stream<List<PublicacionFirestore>> observar() => datos;
  @override
  Future<String> crear(PublicacionFirestore publicacion) =>
      throw UnimplementedError();
  @override
  Future<void> actualizar(PublicacionFirestore publicacion) =>
      throw UnimplementedError();
  @override
  Future<void> eliminar(String id) => throw UnimplementedError();
}

PublicacionFirestore _objeto(String nombre, String categoria, DateTime fecha) =>
    PublicacionFirestore(
      id: nombre,
      nombre: nombre,
      categoria: categoria,
      descripcion: 'Objeto hallado',
      fecha: fecha,
      ubicacion: 'Biblioteca',
      tipo: 'Encontrado',
      latitud: -12.08,
      longitud: -77.03,
    );

void main() {
  testWidgets('filtra documentos remotos por nombre y categoría', (
    tester,
  ) async {
    final repo = _RepositorioFalso(
      Stream.value([
        _objeto('Mochila azul', 'Mochilas', DateTime(2026, 11, 20)),
        _objeto('Llaves', 'Llaves', DateTime(2026, 11, 21)),
      ]),
    );
    final catalogo = CatalogoRemotoViewModel(repo);
    addTearDown(catalogo.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: CatalogoRemoto(
          viewModel: catalogo,
          detalleBuilder: (objeto) =>
              Scaffold(body: Text('Solicitud para ${objeto.nombre}')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Llaves'), findsWidgets);
    expect(find.byType(ObjetoCardContenido), findsWidgets);
    await tester.enterText(find.byType(TextField), 'mochila');
    await tester.pumpAndSettle();
    expect(find.text('Mochila azul'), findsOneWidget);
    expect(find.byType(ObjetoCardContenido), findsOneWidget);
    await tester.ensureVisible(find.text('Ver detalle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver detalle'));
    await tester.pumpAndSettle();
    expect(find.text('Solicitud para Mochila azul'), findsOneWidget);
  });

  testWidgets('muestra error de lectura remota', (tester) async {
    final repo = _RepositorioFalso(Stream.error(StateError('sin permisos')));
    final catalogo = CatalogoRemotoViewModel(repo);
    addTearDown(catalogo.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: CatalogoRemoto(
          viewModel: catalogo,
          detalleBuilder: (objeto) => Scaffold(body: Text(objeto.nombre)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('No se pudo cargar el catálogo'),
      findsOneWidget,
    );
  });
}

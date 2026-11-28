import 'package:flutter_test/flutter_test.dart';
import 'package:ufind/viewmodels/session_controller.dart';

void main() {
  test('Una sesión vacía no concede ningún rol', () {
    final s = SessionController();
    addTearDown(s.dispose);
    expect(s.accesoListo, isFalse);
    expect(s.esAdministrador, isFalse);
    expect(s.esEstudiante, isFalse);
    expect(s.accesoReal, isFalse);
  });

  test('Los roles demo están separados del acceso real', () async {
    final s = SessionController();
    addTearDown(s.dispose);
    s.ingresarDemo('alumno@aloe.ulima.edu.pe');
    expect(s.esEstudiante, isTrue);
    expect(s.esAdministrador, isFalse);
    expect(s.accesoReal, isFalse);
    await s.salir();
    expect(s.accesoListo, isFalse);
    s.ingresarDemo('admin-demo@aloe.ulima.edu.pe', administrador: true);
    expect(s.esAdministrador, isTrue);
    expect(s.esEstudiante, isFalse);
    expect(s.accesoReal, isFalse);
    await s.salir();
    expect(s.uid, isNull);
    expect(s.rol, isNull);
  });
}

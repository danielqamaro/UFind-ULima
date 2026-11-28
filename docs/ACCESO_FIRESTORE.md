# UFind — Acceso con correo y contraseña, sin confirmación por email

Aplicar en `feature/firebase-firestore-base` con Cloud Firestore instalado. Reemplazar los archivos del ZIP respetando sus rutas. El paquete no modifica Gradle ni las dependencias. Publicar el **nuevo** `firestore.rules` en Firebase Console; si se conserva la versión que exige `email_verified`, las cuentas sin confirmar no podrán acceder.

## Flujo

- Inicio: `/sesion` restaura la sesión de Firebase. Sin sesión, abre bienvenida. Con sesión, consulta Firestore desde el servidor.
- Login: correo institucional y contraseña, sin envío de correo de confirmación. No utiliza perfiles locales como identidad o permisos.
- Registro: crea la cuenta en Firebase Auth, conserva nombre y carrera y crea `usuarios/{uid}` con rol `estudiante` automáticamente. Una cuenta anterior sin perfil completa nombre/carrera sin registrarse otra vez. Si falla la red, puede reintentar desde la pantalla de acceso.
- Los perfiles existentes se conservan; el rol se lee de Firestore. El estudiante entra a `/inicio` y el administrador a `/admin`. Las rutas principales comprueban el rol. Las reglas de Firestore son la protección de datos efectiva; los roles se consultan al iniciar/restaurar sesión, no en tiempo real durante una sesión activa.
- Demo: solo debug, cierra la sesión real antes de entrar. No concede UID ni permisos reales. Los otros módulos siguen usando almacenamiento local, incluso en sesiones reales. Usar datos ficticios. No copiar datos demo a Firestore.
- El perfil real se muestra desde Firestore; la edición queda pendiente del responsable de ese módulo.

## Seguridad del prototipo

No se verifica la titularidad del correo: cualquier persona podría registrar una dirección institucional que no le pertenece si aún está libre. El dominio no acredita pertenencia a la universidad. Usar exclusivamente cuentas y datos de prueba bajo control del equipo. No utilizar este estado en producción ni conceder roles administrativos sin confirmar por un medio independiente quién controla la cuenta. El cliente no puede modificar su propio rol ni correo en Firestore. El resto de los permisos por UID y rol se conserva.

## Prueba manual

1. Publicar `firestore.rules` actualizado desde Firestore Database > Reglas.
2. Ejecutar `flutter pub get`, `flutter analyze`, `flutter run` en Android.
3. Entrar con la cuenta ya registrada. Si no tiene perfil, completar nombre/carrera. Confirmar `usuarios/{UID}` con rol estudiante en Firestore y que se abre `/inicio`.
4. Cerrar sesión y entrar de nuevo; cerrar y reabrir la app. El documento no debe duplicarse.
5. Registrar otra cuenta de prueba autorizada. Confirmar alta automática del documento y rol estudiante, sin recibir un correo de confirmación.
6. Para probar administrador, cambiar manualmente el campo `rol` a `administrador` desde Firebase Console solo en una cuenta bajo control del equipo. Cerrar sesión y volver a entrar; debe abrir `/admin`. No hacerlo con cuentas de terceros.
7. `flutter test test/session_roles_test.dart` comprueba roles demo locales, no la red. La prueba de navegación antigua asumía login ficticio y requiere mocks de Auth. Probar reglas con emulador/simulador: sin sesión, estudiante, administrador, acceso cruzado y modificación del rol denegados. No se han ejecutado estas pruebas en este entorno.
8. Si se creó `pruebas_conexion/estado`, eliminar el documento y retirar su excepción temporal de reglas al finalizar las pruebas.

## Entrega al equipo

Revisar `git status`, ejecutar `git add .`, commit y push de `feature/firebase-firestore-base`. Abrir PR con base `develop`, nunca `main`. Tras validar la base, repartir la migración de perfiles, publicaciones/catálogo, solicitudes/reclamos, fotografías y pruebas. Usar `uid`, `rol`, `accesoReal`, `esDemo`, `esAdministrador`, `esEstudiante`. No usar perfiles locales para autorización. Un integrador coordina `app_dependencies.dart`. Aún quedan pruebas de reglas, aislamiento de datos locales, restricciones de duplicidad y la migración de los módulos.

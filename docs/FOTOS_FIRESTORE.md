# Fotos en Firestore

Rama `feature/fotos-en-firestore`. La app guarda imágenes como bytes en Cloud Firestore, sin Storage ni servidor propio. Recodifica fotos de cámara/galería a PNG, elimina los metadatos originales y reduce sus dimensiones hasta un máximo de 200 KiB. Algunas fotos perderán resolución; verificar que sus marcas sigan legibles.

## Activar

1. Copiar todo `firestore.rules` en Firebase Console > Firestore > Reglas y publicar. Las reglas anteriores rechazan las nuevas referencias y colecciones.
2. En Firestore > Índices > Campo único, agregar una exención para el campo `datos` en los grupos `fotos_publicaciones`, `fotos_perfiles`, `fotos_evidencias`, deshabilitando todos sus índices. Alternativa: desplegar `firestore.indexes.json` con Firebase CLI. No se consulta el contenido binario.
3. Ejecutar `flutter pub get` y `flutter run` desde esta rama. Usar cuentas reales de prueba; demo conserva fotos locales.

Las colecciones se crean al guardar. Cada imagen utiliza el ID de su documento padre, con campos `datos` (Blob) y `tipo` (`image/png`). El padre guarda una referencia como `firestore://fotos_publicaciones/ID`, `firestore://fotos_perfiles/UID` o `firestore://fotos_evidencias/ID`. Son referencias internas, no enlaces de navegador.

La foto y su publicación/perfil se escriben en un lote atómico. Editar sobrescribe la imagen; quitar la foto del perfil o de la publicación y borrar un objeto elimina también su imagen. Si falla el guardado, no se informa éxito sin completar la operación. Sin red, Firestore puede mantener la escritura pendiente hasta recuperar conexión.

Las fotos antiguas `file:` no se migran automáticamente: seleccionarlas y guardarlas de nuevo. Se conserva compatibilidad con HTTPS y gs existentes, aunque gs requiere Storage habilitado.

## Permisos

- Publicaciones: miembros leen fotos; administradores escriben y eliminan.
- Perfil: solo el titular lee, escribe y elimina, igual que el contrato vigente de perfiles.
- Evidencia: solo solicitante y administrador leen; el solicitante sube mientras el reclamo está pendiente.
- No se pueden listar colecciones de fotos. Las imágenes se muestran tras confirmar acceso desde servidor; sin red pueden aparecer placeholders para no exponer caché privada de otra sesión.

El detalle remoto permite reclamar con foto de cámara/galería. Mis solicitudes y gestión administrativa utilizan Firestore en sesiones reales, conservando demo local. El ID determinista impide una segunda solicitud del mismo alumno para un objeto, incluso después de su resolución.

## Comprobar

1. Admin: crear un objeto con foto de cámara. Alumno en otro dispositivo: ver la foto en catálogo, detalle y mapa. Repetir con galería.
2. Admin: cambiar o quitar la foto. Alumno: comprobar actualización. Borrar el objeto y comprobar que desaparecen ambos documentos.
3. Alumno: cambiar su foto de perfil, guardar y abrir sesión en otro teléfono. Comprobar también quitar foto.
4. Alumno: reclamar un objeto remoto con foto. Admin: ver la evidencia y aprobar/rechazar. Otro alumno no debe poder leer esa evidencia ni un perfil ajeno.
5. Probar imagen dañada y pérdida de conexión: no debe haber éxito silencioso sin guardar la imagen. Se rechazan originales mayores de 20 MiB y resultados mayores de 200 KiB.

## Verificación ejecutada

- APK debug de Android compilado.
- 12 pruebas de fotos, perfiles y reclamos aprobadas.
- 28 comprobaciones de reglas aprobadas en emulador: permisos, tamaño, evidencia privada y aprobación atómica, entre otras.
- Suite completa: 29 aprobadas y un fallo en `auth_navigation_test.dart`, que espera un mensaje antiguo de login. No se modificaron archivos de autenticación.
- Prueba manual de cámara/galería en dispositivos con Firebase real pendiente después de publicar reglas. No se publicó ni cambió facturación desde esta implementación.

Pruebas Flutter: `flutter test test/fotos_firestore_test.dart test/perfil_test.dart test/reclamos_test.dart test/perfil_widgets_test.dart`.

Pruebas de reglas: `npx --yes --package firebase-tools firebase emulators:exec --only firestore --project demo-ufind-fotos --config firebase.test.json "node test/security/fotos_rules.mjs"`. Requiere Java compatible; solo usa emulador y datos ficticios.

Las cuotas de Firestore de almacenamiento, lecturas y transferencia se comparten con toda la app. Esta solución está acotada a fotos pequeñas para la entrega académica.

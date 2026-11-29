# T10 y T12 — Perfil del estudiante

## Entrega y alcance (29/11/2026)

Rama `feature/firebase-perfiles`, creada desde `origin/develop` en `9f29e45`, en el worktree hermano `UFind-ULima-perfiles`. No incorpora los archivos de `feature/mapas`. No se hicieron commits, merges, push ni despliegues.

T10 implementado: lectura reactiva del perfil propio, edición y guardado de nombre, carrera y teléfono mediante `FirebasePerfilesRepository.actualizarPropio()`. El repositorio existente actualiza `usuarios/{FirebaseAuth.currentUser.uid}`; no se crean documentos duplicados. Correo, UID y rol no son editables. `SessionController.actualizarDatosPerfilRemoto()` refresca exclusivamente los datos visibles del mismo titular, sin cambiar la autorización. Se manejan carga, errores, reintento y guardado en curso. Un cambio de sesión invalida el editor, cancela su suscripción y descarta resultados tardíos.

El modo demo usa exclusivamente `UsuariosViewModel` y almacenamiento local; no construye repositorios Firebase. Las pruebas comprueban esta separación.

## Fotografía: alcance disponible y bloqueo externo

T12 tiene selección y previsualización local, validación básica de extensión y tamaño máximo de 5 MiB (archivo no vacío), avatar predeterminado y visualización de URL HTTPS remota existente. La selección local solo persiste en modo demo. En sesión real no reemplaza la referencia remota al guardar los datos. «Quitar foto» guarda una referencia vacía. No se escriben rutas locales ni Base64 en Firestore.

La subida remota NO está implementada ni habilitada: `docs/SEGURIDAD_T16.md` y `storage.rules`, integrados en `9f29e45`, indican que falta aprobar proveedor, rutas y privacidad; Storage deniega todas las operaciones. No se habilitaron servicios, facturación ni dependencias. Una referencia `gs://` válida se conserva, pero muestra avatar hasta disponer de un mecanismo autorizado de resolución; una URL HTTPS que no carga también muestra avatar.

Coordinar con Eros y Daniel: proveedor y presupuesto, rutas por UID, permisos de lectura/escritura, formatos y límites definitivos, política de reemplazo/eliminación y formato del campo `foto` (URL HTTPS o referencia). Después se podrá subir la imagen, obtener la referencia y llamar al mismo repositorio. No cambiar reglas ni contratos unilateralmente. La seguridad contra clientes manipulados corresponde a las reglas del equipo; las comprobaciones de interfaz no las sustituyen.

## Archivos

Nuevos: `lib/viewmodels/perfil_viewmodel.dart`, `test/perfil_test.dart`, `test/perfil_widgets_test.dart`, `test/foto_perfil_test.dart` y este documento.

Modificados: `lib/services/fotos_service.dart`, `lib/viewmodels/session_controller.dart`, `lib/views/alumno/alumno_perfil.dart`, `lib/views/alumno/editar_perfil.dart`, `lib/views/widgets/foto_perfil.dart` y `lib/views/widgets/selector_foto_perfil.dart`.

Ya existían Firebase Authentication, el repositorio de perfiles, contratos, selector de imágenes y edición local. Se reutilizaron. No se modificaron repositorios compartidos, reglas, administración, solicitudes, rutas ni dependencias declaradas. En el archivo compartido `session_controller.dart` solo se añadió el método de refresco controlado. Revisar ese pequeño cambio al integrar futuros cambios de autenticación.

## Validación ejecutada

- `flutter analyze --no-pub`: sin errores ni warnings; seis avisos informativos preexistentes en `session_controller.dart` y `views/auth/acceso.dart`. El comando termina con código 1 por esos avisos.
- `flutter test --no-pub`: 15 pruebas aprobadas y una fallida preexistente de autenticación (`test/auth_navigation_test.dart:116` espera «Escribe al menos 6 caracteres de prueba», pero la pantalla muestra «Escribe al menos 6 caracteres»). No se modificó ese módulo.
- Las nueve pruebas nuevas de perfil/fotos pasan: guardado y nueva consulta simulados, UID y correo preservados, cambio de sesión, errores/carga, rechazo de perfil ajeno, independencia demo, navegación al guardar, avatar y tamaño/formato de fotos.
- Compilación debug, instalación y arranque en emulador Android API 37 completados. No equivale a una prueba con Firebase real.
- SDK local Flutter 3.47.5 / Dart 3.13.4: `pub get --offline` resolvió `test_api` 0.7.12 y omitió `listen`. Se restauró el lockfile de esta rama tras validar para no introducir cambios centrales de dependencias. Las pruebas usaron esa resolución local; coordinar la versión del SDK antes de CI.

No se utilizaron credenciales reales ni se escribieron documentos de prueba. La persistencia remota se verificó con repositorios simulados, NO con Firebase real. La colección de publicaciones vacía no es un fallo de mapas.

## Prueba manual en Android Studio

1. Abrir `UFind-ULima-perfiles` (no el worktree de mapas), comprobar `feature/firebase-perfiles`, seleccionar el SDK Flutter acordado y ejecutar `flutter pub get`. Revisar cualquier cambio del lockfile antes de integrarlo.
2. Iniciar un emulador o dispositivo y ejecutar `lib/main.dart`. En «Probar estudiante», abrir Perfil → Editar, cambiar los tres campos, guardar y verificar la vista. La foto demo es local.
3. Con una cuenta de prueba autorizada, iniciar sesión real y comprobar que existe `usuarios/{uid}`. Editar nombre/carrera/teléfono, guardar, verificar el mismo documento y que correo/rol no cambiaron. Cerrar sesión, volver a ingresar y comprobar los valores; repetir desde otro dispositivo. No crear un segundo documento.
4. Probar sin conexión/permisos, reintento y cambio de sesión durante edición. No deben aparecer datos de otra cuenta. Confirmar con el responsable las reglas efectivamente desplegadas: los archivos locales no prueban su despliegue.
5. Seleccionar una imagen: en sesión real es vista previa, no subida. Una URL HTTPS previamente autorizada debe verse; una referencia ausente o no cargable debe mostrar avatar. La persistencia de una foto recién seleccionada entre dispositivos queda pendiente del almacenamiento aprobado.
6. Para mapas, abrir por separado `UFind-ULima-mapas` en `feature/mapas`. Seguir `docs/MAPAS.md`. Cuando administración registre una publicación real autorizada, comprobar aparición y cambio de estado en vivo sin reiniciar. No crear publicaciones desde este módulo.

## Integración

T03/T05 permanecen en `feature/mapas`, con nueve pruebas específicas aprobadas y el mismo resultado de análisis (seis avisos preexistentes). Se añadieron O1, O2 y N con coordenadas derivadas de geometría OSM documentada; el catálogo tiene 24 puntos verificados y nueve pendientes, no marcadores por objeto. Ver fuentes y detalles en `docs/MAPAS.md` de esa rama.

Mapas y perfiles son entregas separadas candidatas a revisión, no una garantía de aceptación Firebase real. Mapas parte de `2417160` y aún no incluye los cambios de seguridad más recientes de develop. Perfiles parte de `9f29e45`. No se hizo merge automático. Antes de aprobar PR, ejecutar las pruebas manuales remotas, resolver con el responsable la prueba de autenticación preexistente y acordar el SDK. T12 no debe declararse completo como subida remota mientras continúe el bloqueo de almacenamiento.

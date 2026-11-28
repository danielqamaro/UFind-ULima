# UFind — Base compartida de Firestore

Base: develop, commit 43a4c6c0de1ff173e59ac63510da7f24d1b0ac7a.
Rama sugerida: feature/firebase-firestore-base. Este paquete añade archivos; no reemplaza modelos, repositorios locales ni pantallas.

## Instalación

1. Guardar y comprobar los cambios locales de Authentication. Si hay cambios pendientes, guardarlos en un commit de la rama de trabajo antes de cambiar de rama. No hacer reset ni force push.
2. Crear Firestore Standard, ID (default), modo producción en el proyecto findulima si aún no existe.
3. Crear rama desde develop actualizado. Copiar el contenido del ZIP a la raíz del proyecto. Si ya existen firebase.json o firestore.indexes.json, integrar sus contenidos en vez de reemplazarlos.
4. Ejecutar `flutter pub add cloud_firestore`, `flutter analyze`, `flutter run`. La versión se resolverá junto con firebase_core y firebase_auth.
5. Desde Firebase Console > Firestore > Reglas, pegar el contenido de firestore.rules y pulsar Publicar. No instalar CLI ni activar modo prueba. El archivo del repositorio por sí solo no despliega las reglas. Comprobar reglas en simulador o emulador antes de usar datos reales.
6. En Firestore > Datos crear únicamente el documento de prueba `pruebas_conexion/estado`, campo mensaje (string) = Conexion exitosa con Firestore. Escribirlo desde la consola, no desde Flutter. Tras probar, eliminar documento y bloque de reglas temporal.

## Contrato de datos

| Colección | ID documento | Campos |
|---|---|---|
| usuarios | UID de Firebase Auth | nombre, correo, carrera, telefono, foto, rol (estudiante/administrador), fechaRegistro |
| publicaciones | ID automático String | nombre, categoria, descripcion, fecha, ubicacion, estado, tipo, usuario, contacto, edificio, piso, referencia, fotografia, latitud, longitud, usuarioId, fechaRegistro |
| solicitudes | ID automático String | objetoId, objetoNombre, usuarioId, correo, nombreSolicitante, telefono, descripcion, fotoEvidencia, fecha, estado, motivoRechazo, fechaResolucion, notificacionLeida |

- No guardar contraseñas. ID del documento se obtiene de doc.id, sin duplicarlo. `objetoId` referencia el ID de la publicación. No usar correo como clave de relaciones. `usuarioId` de publicaciones es el administrador creador; el de solicitudes es el alumno solicitante.
- `fecha`, `fechaRegistro`, `fechaResolucion`: Timestamp en Firestore. `fecha` de publicación es la fecha del objeto indicada por el administrador; las fechas de creación y resolución usan serverTimestamp. `fechaResolucion` es null hasta resolver. Modelos remotos usan DateTime, algunas fechas son null durante escrituras pendientes.
- Coordenadas numéricas. Estados de publicaciones: Disponible, Reclamado, Entregado. Estados de solicitudes: Pendiente, Aprobada, Rechazada.
- El formulario de reclamo usa la misma colección solicitudes. No crear reclamos por separado.
- Foto/fotografia/fotoEvidencia: cadena vacía o referencia HTTPS/gs://. No guardar rutas de archivos del móvil. No guardar datos personales reales de terceros en publicaciones; `usuario` y `contacto` son visibles para miembros. Usar solo datos de contacto institucionales si son necesarios. Storage y sus reglas son trabajo posterior. No publicar fotos ni URLs de evidencia sin revisar su privacidad.
- Tema y preferencias se conservan en SharedPreferences. Los repositorios locales se mantienen para modo demo y transición; no migrar automáticamente datos demo al servidor.

## Reglas y alta de cuentas

Para datos reales se exige correo institucional verificado y perfil remoto. No basta con que el texto del correo termine en el dominio. La excepción temporal de lectura de `pruebas_conexion/estado` solo requiere sesión institucional, sin verificación, y no concede ningún otro permiso.

Tras el registro real, el responsable de autenticación debe incorporar un flujo que envíe el correo de verificación, espere confirmación y recargue el usuario/token. En una pantalla de prueba, con sesión real iniciada:

```dart
import 'package:ufind/services/firestore/firestore_base.dart';
import 'package:ufind/repositories/firestore/repositorios_firestore.dart';

// Dentro de una función async, no en main antes de iniciar sesión:
final base = FirestoreBase();
print(await base.probarConexion());
await base.enviarVerificacion(); // Solo al solicitar el envío, no en cada rebuild.
// Después de que la persona confirme el enlace:
if (await base.comprobarVerificacion()) {
  await FirebasePerfilesRepository(base).crearPropio(nombre: 'Nombre de prueba');
}
```

En la integración real obtener nombre y carrera del formulario, no usar el literal de prueba. `crearPropio` es idempotente: no sobrescribe el perfil ni el rol existentes. El perfil se consulta/edita solo por su titular; correo y rol no se modifican desde el cliente. Para asignar administrador, un miembro autorizado del proyecto debe cambiar manualmente `usuarios/{uid}.rol` a `administrador` en Firebase Console después de que el usuario verificado cree su perfil. Nunca aceptar rol desde registro. Las rutas y botones admin todavía necesitan protección con el rol real y restauración de sesión. El modo demo debe continuar exclusivamente con repositorios locales y sin sesión real.

## Contratos y uso por módulos

- `PerfilesRemotos`: observarPropio, crearPropio, actualizarPropio.
- `PublicacionesRemotas`: observar, crear (devuelve ID), actualizar, eliminar.
- `SolicitudesRemotas`: observarPropias (consulta por UID obligatoria), observarTodas (administrador), crear (devuelve ID), resolver, marcarLeida.
- Los métodos concretos están en `repositorios_firestore.dart`. No escribir listas completas en Firestore. Las consultas no exigen índices compuestos inicialmente; si se añaden filtros/ordenamientos, documentar índices necesarios.
- La aprobación usa transacción y marca el objeto Reclamado al resolver una solicitud Aprobada. El rechazo requiere motivo. Las reglas comprueban la transición atómica de aprobación; la eliminación de publicaciones y otros cambios de estado son permisos administrativos. La política de solicitudes pendientes duplicadas por usuario/objeto todavía requiere diseño (un documento de bloqueo determinista o transacción con índice auxiliar). No asumir que está resuelta por los IDs automáticos.
- Cada integrante debe adaptar su ViewModel y pantallas a los modelos nuevos y probar sus operaciones. No sustituir `int` por `String` en el modelo local sin actualizar todos sus consumidores. Solo un integrador debe modificar app_dependencies.dart. Cancelar suscripciones al cambiar de sesión y evitar que datos cacheados de un usuario se muestren a otro; no iniciar consultas remotas antes del login/verificación. Aún no se conecta ningún repositorio remoto a la interfaz.

## Pruebas de aceptación antes del merge

- `flutter analyze` sin errores nuevos; ejecutar la app y probar login, registro y logout, incluida salida desde panel admin y perfil alumno.
- Usuario real: prueba de conexión desde servidor, verificación por email y alta de perfil; editar datos sin cambiar rol/correo.
- Reglas: sin auth/demo denegado; estudiante no lee otro perfil ni solicitudes ajenas, no escribe publicaciones, no cambia rol, no aprueba; admin puede CRUD publicaciones y resolver; estudiante consulta solo sus solicitudes y marca notificación resuelta como leída. Comprobar que dos aprobaciones concurrentes no reservan el mismo objeto simultáneamente mediante el flujo del repositorio. Usar pruebas ficticias con cuentas de prueba autorizadas, no datos personales reales.
- Firestore rules no han sido desplegadas ni probadas en emulador desde ChatGPT. El paquete no incluye cambios de pubspec.lock porque Flutter debe resolverlos localmente. No se ha ejecutado compilación.

## Entrega al equipo

Después de probar, `git add` únicamente los archivos nuevos y pubspec.yaml/pubspec.lock, commit, push de feature/firebase-firestore-base. Abrir PR con base develop y compare feature/firebase-firestore-base, nunca main. Los compañeros crean sus ramas desde develop una vez fusionada la base.

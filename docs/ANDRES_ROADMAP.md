# Trabajo de Andrés: catálogo y fotografías

Roadmap funcional consultado el 28/11/2026: T07 y T09. Base: rama `develop`.

## T04 · Decisión de almacenamiento

Se eligió Cloud Storage for Firebase por su integración con el Firebase Auth y
Firestore ya presentes. **No se ha habilitado Storage ni la facturación.** Según
Firebase, Storage requiere el plan Blaze incluso para la cuota gratuita. Antes
de desplegar, el responsable del proyecto debe autorizar ese plan o acordar un
proveedor alternativo y revisar los límites de gasto.

Referencia: https://firebase.google.com/docs/storage/faqs-storage-changes-announced-sept-2024

## T07 · Catálogo remoto

Las sesiones reales comparten una suscripción a `publicaciones` de Firestore.
El catálogo y los objetos recientes muestran carga, vacío y error; búsqueda por
nombre, categoría y rango de fechas se aplican a los documentos recibidos.
El modo demo conserva sus datos locales. El detalle remoto usa el ID String de
Firestore y muestra los datos del documento. El reclamo remoto depende de T13
(Joshua), por lo que aún no se inicia desde este detalle.

La suscripción se cancela al salir de la pantalla o cambiar de UID para evitar
que una sesión conserve datos de otra cuenta.

La consulta actual recibe la colección completa y filtra en el dispositivo.
Si el volumen crece, añadir paginación y campos de búsqueda normalizados.

## T09 · Servicio de fotografías

`FotosRemotasService` permite cargar JPG, PNG o WebP de hasta 5 MB en rutas
separadas para publicaciones, perfiles y evidencias. Devuelve `gs://`, no rutas
locales ni URLs públicas. `FotoStorage` descarga con Firebase Auth para que las
reglas de Storage controlen quién puede leer; `FotoObjeto` reconoce esas rutas.
El servicio expone `subirPublicacion`, `subirPerfil` y `subirEvidencia` para que
los formularios de Eros, Antonio y Joshua lo utilicen en sus módulos.

Para activar el flujo falta: autorizar un proveedor/bucket, y que Angello
incorpore las reglas de Storage en `firebase.json` y las despliegue. Las reglas
deben permitir lectura de publicaciones a miembros; escritura de publicaciones
solo a administradores; lectura/escritura de perfil solo al UID dueño; y lectura
de evidencias solo al UID dueño o administrador. Deben limitar formato/tamaño a
los aceptados por el servicio. Eros, Antonio y Joshua conectan la carga en sus
formularios (T11, T10 y T13).
No cargar en la pantalla administrativa actual: sus publicaciones aún se
guardan localmente y dejarían archivos remotos huérfanos.

Antes de habilitar evidencias reales, revisar retención y privacidad de fotos.

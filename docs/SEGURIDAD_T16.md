# Seguridad T16

Las reglas de Firestore limitan perfiles y solicitudes al titular, reservan la gestión de publicaciones y la resolución de solicitudes al administrador y evitan modificar el rol o el correo desde el cliente. Se eliminó el acceso temporal a `pruebas_conexion/estado`; el método de diagnóstico antiguo que lo lee dejará de funcionar cuando se publiquen estas reglas.

Storage deniega todas las operaciones hasta que se aprueben el proveedor y un contrato de rutas y privacidad para las fotos. No habilita Storage ni facturación. Las reglas locales no se aplican al proyecto Firebase hasta que se publiquen; revisar y probar antes de desplegar. Los enlaces de descarga con token existentes pueden tener un modelo de acceso distinto y deben revisarse y revocarse si corresponde.

## Comprobación con el emulador o simulador de reglas

Usar cuentas y datos ficticios. Crear perfiles de dos estudiantes y un administrador desde un entorno privilegiado. Probar tanto acceso directo como consultas:

1. Sin sesión y con correo fuera del dominio: lecturas y escrituras denegadas.
2. Estudiante: crear su perfil como estudiante; denegar creación como administrador, modificación de rol o correo y lectura de otro perfil.
3. Estudiante: leer publicaciones; denegar crearlas o editarlas. Crear una solicitud propia pendiente para un objeto disponible; denegar solicitudes con UID o correo ajenos, leer solicitudes ajenas, resolverlas y marcar pendientes como leídas. Consultar las propias con filtro `usuarioId` igual a su UID; una consulta sin filtro debe fallar.
4. Administrador: crear y editar publicaciones, consultar solicitudes y rechazar con motivo. Aprobar en transacción junto con el cambio del objeto de Disponible a Reclamado; denegar aprobación aislada.
5. Ambos roles: denegar acceso a `pruebas_conexion/estado` y lectura/escritura de cualquier ruta de Storage.

Las reglas no garantizan por sí solas la ausencia de solicitudes duplicadas; el diseño concurrente corresponde a la tarea T08/T13/T14. La verificación de correo tampoco está implementada: el dominio no acredita identidad. No usar datos reales hasta resolverlo. Los módulos remotos aún dependen del trabajo de los demás integrantes.

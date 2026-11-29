# Mapa de edificios y publicaciones

## Ampliación del módulo (29/11/2026)

Trabajo realizado en el mismo worktree y rama `feature/mapas`. Se conservaron
todos los archivos modificados y nuevos previos. Sin commits, push ni PR.
El catálogo contiene 24 puntos cartográficos contrastados y 9 entradas pendientes.
Verificado significa que una fuente consultada publica ese punto: no implica
levantamiento topográfico ni garantía de acceso actual a cada edificio.

Implementado en feature/mapas desde origin/develop c70c8a0. Se usó un worktree
separado para conservar los cambios de pubspec del directorio original.

## Catálogo y fuentes (consulta: 29/11/2026)

El catálogo está en lib/models/ubicacion_campus.dart. Cada elemento contiene un
ID, nombre, latitud, longitud y alias explícitos. Los puntos son referencias
cartográficas de edificios, no coordenadas de objetos ni instrucciones de acceso.

| ID | Nombre | Latitud | Longitud | Fuente de coordenadas |
| --- | --- | --- | --- | --- |
| A1 | Edificio A1 | -12.08430 | -76.97283 | https://mapcarta.com/W400650036 (OSM way 400650036) |
| A2 | Edificio A2 | -12.08465 | -76.97274 | https://mapcarta.com/es/W400650032 |
| B | Edificio B | -12.08415 | -76.97253 | https://mapcarta.com/W400650037 |
| C | Edificio C | -12.08423 | -76.97208 | https://mapcarta.com/es/W1125253714 |
| D3 | Edificio D3 | -12.08473 | -76.97187 | https://mapcarta.com/W400643615 |
| E1 | Edificio E1 | -12.08504 | -76.97202 | https://mapcarta.com/W1108851297 |
| E2 | Edificio E2 | -12.08527 | -76.97220 | https://mapcarta.com/es/W1052153550 |
| E3 | Edificio E3 | -12.08539 | -76.97196 | https://mapcarta.com/W1105599116 |
| F2 | Edificio F2 | -12.08417 | -76.97078 | https://mapcarta.com/es/W400650854 |
| G | Edificio G | -12.08398 | -76.97058 | https://mapcarta.com/W400650855 (OSM way 400650855) |
| H | Edificio H | -12.08425 | -76.97025 | https://mapcarta.com/es/W421699572 |
| I1 | Edificio I1 | -12.08463 | -76.97065 | https://mapcarta.com/es/W1052153441 |
| I2 | Edificio I2 | -12.08453 | -76.97041 | https://mapcarta.com/es/W400650856 |
| J | Edificio J | -12.08539 | -76.97163 | https://mapcarta.com/es/W400648403 |
| K | Edificio K | -12.08563 | -76.97174 | https://mapcarta.com/W421699573 |
| L1 | Edificio L1 | -12.08562 | -76.97149 | https://mapcarta.com/W1052153554 |
| L2 | Edificio L2 | -12.08574 | -76.97157 | https://mapcarta.com/W1052153555 |
| L3 | Edificio L3 | -12.08566 | -76.97130 | https://mapcarta.com/W1052153556 |
| P | Edificio P | -12.08663 | -76.96895 | https://mapcarta.com/W1565865420 |
| N | Edificio N | -12.085839 | -76.970444 | https://www.openstreetmap.org/relation/14044115 |
| O1 | Edificio O1 | -12.085026 | -76.969868 | https://www.openstreetmap.org/way/1052153493 |
| O2 | Edificio O2 | -12.085344 | -76.969873 | https://www.openstreetmap.org/way/1052153492 |
| BIBLIOTECA | Biblioteca Antonio Pinilla (M) | -12.08492 | -76.97115 | https://mapcarta.com/es/N10117134785 |
| PARQUE_CRUZ_DEL_SUR | Parque Cruz del Sur | -12.08647 | -76.97015 | https://mapcarta.com/W1311378475 |

El plano oficial de mayo de 2024 confirma los códigos A1, A2, B, C, D1–D3,
E1–E3, F1–F2, G, H, I1–I2, J, K, L1–L3, N, O1–O2 y P:
https://www.ulima.edu.pe/sites/default/files/event/file/zonasseguras-a4-may2024.pdf
La página oficial de contacto también identifica A1 como sede de objetos perdidos:
https://www.ulima.edu.pe/la-universidad/ubicacion-y-contacto

D1, D2 y F1 quedan pendientes de coordenadas (latitud/longitud null).
Los quioscos A/B/C y la losa deportiva multiusos también constan en ese plano,
pero quedan pendientes. No se estimaron posiciones a partir del dibujo ni se
reutilizaron las coordenadas ficticias de publicaciones_demo.dart. Un plano de
2024 no certifica por sí solo la vigencia de todas las zonas en 2026.

Fuentes oficiales adicionales:

- https://www.ulima.edu.pe/campus confirma F1 y cafeterías en O y F2.
  Cafetería F2 es alias del edificio F2: se agrupa por edificio, sin duplicar
  el punto. Cafetería O queda pendiente; no se presupone O1 u O2.
- Cafetería principal existe en los datos demo, pero su identidad oficial es
  ambigua; se registra como pendiente independiente, sin alias genérico
  «Cafetería» que pudiera mezclar varios locales.
- https://ulima.libcal.com/ identifica Biblioteca en M. La ficha española de
  Mapcarta corresponde a Antonio Pinilla y conserva el punto ya implementado.
  La ficha inglesa del MISMO nodo aún muestra -12.08535, -76.97191 junto a E3:
  discrepancia temporal documentada, no dos bibliotecas vigentes. Se usa la
  versión española más reciente, concordante con el traslado oficial a M.
  M y Edificio M son alias de BIBLIOTECA para evitar dos marcadores superpuestos.
  Las publicaciones históricas que solo dicen Biblioteca no permiten determinar
  si se referían a la sede antigua: mantienen el texto y se agrupan en la actual.
- https://www.ulima.edu.pe/sites/default/files/page/files/au_12.03.2025_10am.pdf
  confirma la construcción del parque Cruz del Sur y el servicio médico en C.

Los puntos de Mapcarta proceden de OpenStreetMap (W: way, N: node). Se usan como
referencias de edificio/zona, no de entrada ni de objeto. Los alias históricos
proceden de las fichas respectivas: V→A1, C→A2, H→C, F→D3, E→E1, E1→E2,
LL→E3, CH→F2, I→G, Q→H, S→I2, D→J, O→K, Wb→L1, Wc→L2, Wa→L3;
se exige el prefijo literal «Pabellón» para estos nombres antiguos.
Por ejemplo «E1» es E1 y «Pabellón E1» es E2; no se elimina el prefijo.

La asociación acepta ID, nombre completo y alias explícitos; ignora mayúsculas,
tildes y espacios repetidos. Pabellón V se asocia a A1 conforme a la fuente
cartográfica; Biblioteca se asocia a Biblioteca Antonio Pinilla. No utiliza
coincidencias parciales ni proximidad geográfica.

Tres publicaciones demo quedan sin punto verificado: Cafetería principal
está reconocida como pendiente; Complejo deportivo y Laboratorio de Ciencias
siguen desconocidos. Pabellón R ahora se reconoce como N. La fuente oficial sitúa el complejo deportivo en
Mayorazgo, Ate: no debe confundirse con la losa del campus principal.
No se inventó una equivalencia para Laboratorio de Ciencias.
La cantidad sin punto se consulta con el icono de información del encabezado.
El detalle pendiente/desconocido conserva los textos y NO construye un mapa.

## Correspondencia y búsqueda

### Verificación adicional de O1, O2 y N

La ficha oficial 2026 confirma los rótulos O1, O2 y N:
https://www.ulima.edu.pe/sites/default/files/section_web/files/info_sheet_2026.pdf
Se consultó directamente la API pública de OpenStreetMap (29/11/2026), sin
depender de que Mapcarta indexe cada edificio:

- https://api.openstreetmap.org/api/0.6/way/1052153493/full (O1, versión 2).
- https://api.openstreetmap.org/api/0.6/way/1052153492/full (O2, versión 4).
- https://api.openstreetmap.org/api/0.6/relation/14044115/full (N, versión 5).

Los tres puntos se calcularon como centroides de área de sus polígonos en
longitud/latitud, redondeados a seis decimales. Para N se restaron las áreas de
los anillos interiores 1017409972 y 1017409973 al exterior 1052153573. Se comprobó
que cada centro pertenece al polígono y que el de N no cae en sus patios.
Son puntos representativos derivados de geometrías verificadas, no posiciones
medidas por GPS ni estimaciones sobre el dibujo del plano. O1/O2 están etiquetados
como building:part (torres), por eso no aparecían como edificios independientes
en algunas búsquedas. Alias OSM: Torre A→O1, Torre B→O2, Pabellón R→N.
La anotación fixme de N afecta alturas/pisos, no identifica coordenadas inventadas.

`ubicacionesCampus` es la única lista. `obtenerUbicacionesVerificadas()` filtra
los puntos dibujables; `buscarUbicacionPorId()` consulta IDs y
`buscarUbicacion()` reconoce ID/nombre/alias completos. `buscarUbicaciones()`
permite coincidencias parciales solo para la búsqueda del usuario.
Se normalizan espacios, mayúsculas y tildes (también acentos combinados).

Los modelos local/remoto ya almacenan edificio, ubicacion, piso, referencia y
coordenadas. `PublicacionMapa.ubicacionCampus` usa `relacionarUbicacion()`:
busca edificio y el texto completo de ubicacion. Si solo uno coincide lo usa;
si ambos coinciden con lugares diferentes, deja la publicación sin asociación.
No extrae códigos desde frases libres, no usa proximidad ni cambia Firestore.
Piso y referencia se muestran literalmente, no se utilizan para adivinar edificios.

TextField + setState filtran el catálogo; ListView.builder presenta coincidencias
y señala las pendientes. Seleccionar un punto verificado centra MapController
con zoom 19, lo resalta y abre su panel. Seleccionar una pendiente abre el panel
sin mover el mapa. Se pueden consultar así las publicaciones de Cafetería principal.
Una búsqueda sin coincidencias muestra un mensaje breve.

Los marcadores tienen código corto, borde naranja #F36F21, superficie según tema
y relleno naranja al seleccionarse. Las áreas táctiles son de 44×48 o 60×48.
Se redujo el ancho anterior de 110 px. Botones de zoom y búsqueda permiten
acceder a edificios próximos; al alejar mucho aún pueden solaparse etiquetas.
No se desplazan coordenadas para separar marcadores ni se añaden clusters.
El panel redondeado ocupa el 75% disponible, tiene lista desplazable y mantiene
Disponible como filtro inicial, además de Reclamado, Entregado y Todos.

## Flujo sencillo

MapaCampusScreen crea MapaViewModel, un ChangeNotifier específico del mapa.
En sesión real, reutiliza FirebasePublicacionesRepository.observar(). Cada
snapshot reemplaza la lista de lectura y llama a notifyListeners. La pantalla
y el panel tienen ListenableBuilder, por eso se actualizan aunque el panel
permanezca abierto. El filtro usa setState y la lista usa ListView.builder.

En demo escucha PublicacionesViewModel. No crea el repositorio Firebase ni
copia datos locales al servidor. Al cambiar la sesión cancela la escucha,
limpia los resultados y descarta eventos de suscripciones anteriores.

PublicacionMapa conserva el ObjetoPublicacion local o la PublicacionFirestore
remota y expone sus textos para lectura. No crea IDs ficticios: el ID local
sigue siendo int y el documento remoto conserva String.

DetalleObjetoScreen mantiene su constructor local y añade uno remoto de
consulta. Los reclamos locales conservan su comportamiento; el detalle remoto
no llama al formulario local porque este requiere int. La integración de
reclamos remotos corresponde al responsable de ese módulo.

MapaBase dibuja siempre los puntos verificados del catálogo, independientemente del número de objetos.
MapaDetalleScreen reutiliza ese mapa, centra y destaca el edificio reconocido,
y muestra piso y referencia. Se mantienen zoom y desplazamiento.

FotoObjeto admite imágenes HTTPS además de assets/archivos locales y muestra
un reemplazo si fallan. Referencias gs:// requieren resolver una URL de descarga
en el trabajo futuro de Storage; aquí no se agrega esa dependencia.

## Coordinación

- Con Eros (administración): acordar un selector de edificio/zona alimentado por
  este catálogo, conservar piso y referencia libres y definir cómo registrar
  lugares pendientes sin coordenadas ficticias. No cambiar aún el retorno
  LatLng del selector actual. No se le enviaron mensajes ni se editó su módulo.
- Con Daniel (contratos/integración): añadir en un cambio futuro y coordinado
  `ubicacionId` opcional a DTO, lectura, escritura y validaciones. Documentos
  anteriores continuarían usando la correspondencia textual; IDs de publicaciones
  y solicitudes seguirían intactos. No migrar automáticamente documentos.
  Acordar prioridad de ubicacionId, conflictos con textos y alias históricos.
  Revisar también si latitud/longitud pueden ser nulas: el parser actual exige
  números y fecha Timestamp, por lo que un documento antiguo mal formado puede
  provocar error del stream completo. Este módulo presenta error/reintento;
  el cambio del parser compartido corresponde a esa coordinación.

- Daniel: no se modificaron app_dependencies.dart ni las rutas generales.
  El mapa instancia el repositorio existente únicamente con accesoReal; se
  puede centralizar su inyección cuando se acuerde la integración compartida.
- Administración: seleccionar_ubicacion.dart sigue devolviendo LatLng mediante
  Navigator.pop. Su formulario pide edificio/piso/referencia por separado.
  Para seleccionar edificios habría que devolver UbicacionCampus y completar
  edificio/coordenadas desde el catálogo. No se cambió ese contrato, formulario,
  persistencia ni selección manual. MapaBase acepta el parámetro objetos antiguo
  por compatibilidad, pero ya no dibuja publicaciones individuales.
- Datos: acordar ubicacionId y una migración compatible con edificio como
  alternativa para documentos antiguos. Antes de añadirlo hay que revisar
  formulario, modelos, repositorios y validaciones/reglas con sus responsables.
  Este trabajo no modifica el contrato ni las reglas.
- Catálogo/reclamos: la pestaña Objetos sigue local incluso en sesiones reales,
  conforme a la base existente. Solo Mapa consulta publicaciones remotas.

## Validación y comprobación manual

La ampliación ejecutó `flutter analyze --no-pub`: sin errores ni advertencias
en mapas; salida 1 por seis avisos informativos preexistentes (abajo).
`flutter test --no-pub`: 15 pruebas pasaron y una falló, en
auth_navigation_test.dart:116. Espera «Escribe al menos 6 caracteres de prueba»
pero login.dart:219 produce «Escribe al menos 6 caracteres». No se modificó
autenticación ni su prueba por estar fuera del alcance. Las pruebas de mapas
pasaron, incluidas normalización, conflictos, pendientes, demo, snapshots,
filtros, error/reintento, cancelación, panel reactivo y navegación al detalle.
Se añadió una prueba de búsqueda, centrado y lista vacía a 360×640 sin overflow;
la prueba de búsqueda pendiente también utiliza tema oscuro.
La ejecución final aislada de mapas pasó sus 9 pruebas después del ajuste de zoom.

Se compiló e instaló debug en `emulator-5554` (Android 17/API 37). Se abrió una
sesión demo, la pestaña Mapa y se comprobó visualmente la carga de teselas,
marcadores, búsqueda y navegación inferior. En la compilación final se buscó A1,
se abrió su panel con Mochila negra y se navegó al detalle del objeto.
Se compactaron las etiquetas y
se usa zoom 18 inicial para distinguir edificios próximos. La atribución se
ubica abajo a la izquierda para evitar la mascota del contenedor existente.
No se probó una cuenta real de Firebase ni se escribieron documentos remotos:
la comprobación del stream utiliza un repositorio simulado, no el servidor.

## Archivos de esta ampliación

Se editaron los archivos ya existentes en el worktree, incluidos los nuevos sin commit:

- lib/models/ubicacion_campus.dart: catálogo único, pendientes, alias y búsqueda.
- lib/models/publicacion_mapa.dart: lectura de ubicacion y correspondencia común.
- lib/viewmodels/mapa_viewmodel.dart: agrupación y conteo según esa correspondencia.
- lib/views/widgets/mapa_base.dart: solo puntos verificados, marcadores y zoom.
- lib/views/alumno/mapa_campus.dart: búsqueda, selección y panel de publicaciones.
- lib/views/alumno/mapa_detalle.dart: mapa verificado o información textual desplazable.
- test/mapas_test.dart y test/mapa_widgets_test.dart: cobertura ampliada.
- docs/MAPAS.md: fuentes, decisiones, límites y pasos de comprobación.

No se agregaron dependencias ni se modificaron pubspec/lock, formulario admin,
modelos/contratos/repositorios compartidos o reglas. Se conservaron sin cambios
adicionales los avances en AndroidManifest.xml, alumno_inicio.dart,
detalle_objeto.dart y foto_objeto.dart.

## Ejecutar en Android Studio

Abrir la raíz de ESTE worktree, verificar `feature/mapas` y seleccionar el SDK
Flutter del equipo. Ejecutar `flutter pub get` si falta resolver dependencias,
seleccionar un emulador o teléfono y ejecutar lib/main.dart. Para comprobar:

1. Ingresar → Probar como estudiante → Mapa.
2. Buscar A1, seleccionar Edificio A1, abrir Mochila negra y su ubicación.
3. Buscar A2 (lista vacía), O1, O2, N, D1 (pendiente), Biblioteca y Cafetería principal.
4. En G cambiar Disponible/Reclamado/Entregado/Todos. Acercar/alejar el mapa.
5. Repetir en tema oscuro y dispositivo pequeño; volver con la flecha o Atrás.
6. Con una cuenta real autorizada, comprobar snapshots y estados según la lista
   manual de integración de abajo. Las pruebas no sustituyen esta validación.

Comandos: `flutter analyze`, `flutter test`, y para aislar mapas
`flutter test test/mapas_test.dart test/mapa_widgets_test.dart`.
En esta sesión se usó `--no-pub` para conservar la resolución existente.

Nota histórica de la primera implementación (no es el resultado de esta ampliación):

flutter analyze: sin errores nuevos; seis avisos informativos preexistentes en
session_controller.dart y views/auth/acceso.dart.
Las pruebas de mapas usan un repositorio simulado, y las de widgets bloquean
HTTP; no demuestran acceso a Firebase ni carga real de teselas Android.
Pasaron nueve pruebas: mapas_test.dart, mapa_widgets_test.dart,
session_roles_test.dart y reclamos_test.dart. La resolución local de Flutter
usó test_api 0.7.12 en vez de 0.7.14 y retiró listen; se restauró pubspec.lock
al contenido de develop al finalizar para no entregar cambios de dependencias.
pubspec.yaml no fue modificado. El SDK del equipo puede resolver versiones
transitivas distintas al ejecutar flutter pub get.

Se añadió INTERNET al manifiesto principal (también necesario en release).
TileLayer usa HTTPS de OpenStreetMap, identifica la aplicación y conserva
atribución visible. No se añadieron permisos de ubicación ni GPS.

Antes de integrar:

1. Abrir este worktree en Android Studio y ejecutar en Android, en debug y release.
   Verificar carga de teselas, atribución, zoom, desplazamiento y pulsación.
2. Entrar en demo, abrir A1 y comprobar Mochila negra; navegar al detalle y mapa.
   Probar filtros, edificio vacío, fotos ausentes, pantalla pequeña y tema oscuro.
3. Con una cuenta de prueba autorizada, crear/modificar publicaciones de prueba
   mediante el flujo remoto del equipo o consola. Con el panel abierto, cambiar
   edificio y estado, añadir y eliminar publicaciones. El mapa debe mantener
   exactamente el mismo número de marcadores.
4. Probar edificio desconocido, D1 pendiente, colección vacía, error de permisos,
   desconexión y reintento. Firestore puede servir caché sin reportar error de red;
   la interfaz no afirma que cada snapshot venga del servidor.
5. Cerrar sesión y alternar usuarios/demo sin mostrar resultados anteriores.
6. Verificar el selector manual administrativo y el flujo de reclamo local.

No se ejecutaron escrituras en Firestore ni se desplegaron reglas.
No se hicieron commits, push ni Pull Requests.

<div align="center">

<img src="docs/readme/portada-ufind.png" width="100%" alt="Portada de UFind: aplicación móvil de objetos perdidos y encontrados para la comunidad universitaria" />

<br />

![Flutter](https://img.shields.io/badge/Flutter-Framework-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-Lenguaje-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![MVVM](https://img.shields.io/badge/Arquitectura-MVVM-F36F21?style=for-the-badge)
![Estado](https://img.shields.io/badge/Estado-Prototipo%20acad%C3%A9mico-4A5568?style=for-the-badge)

### 🔎 Encuentra lo que perdiste. Ayuda a que otros recuperen lo suyo.

**UFind** es una aplicación móvil académica diseñada para facilitar la consulta, localización y recuperación de objetos encontrados dentro de la **Universidad de Lima**.

[Descripción](#-descripción-de-la-aplicación) · [Funcionalidades](#-funcionalidades) · [Pantallas](#-pantallas) · [Navegación](#-flujo-de-navegación) · [Tecnologías](#-tecnologías-utilizadas) · [Ejecutar](#-cómo-ejecutar-el-proyecto)

</div>

---

## 📌 Descripción de la aplicación

### Descripción general

**UFind** es un prototipo de aplicación móvil de **objetos perdidos y encontrados** que centraliza publicaciones de objetos hallados en el campus, facilita su búsqueda y permite enviar solicitudes de recuperación para revisión de Administración.

| | |
|:--|:--|
| **Nombre** | UFind |
| **Ámbito** | Universidad de Lima |
| **Tipo de solución** | Aplicación móvil desarrollada con Flutter |
| **Público objetivo** | Estudiantes y personal administrativo de la universidad |
| **Modalidad actual** | Sesiones reales con Firebase y modo de demostración con datos locales |

### 🎯 Problema que busca resolver

Cuando una persona pierde un objeto dentro del campus, puede no saber si alguien lo encontró, dónde fue localizado o a quién acudir. Una consulta dispersa dificulta relacionar al propietario con los objetos recuperados.

**UFind propone un punto de consulta centralizado**: los objetos publicados pueden encontrarse por nombre, categoría, fecha y pabellón; después, el estudiante puede revisar la información y enviar una solicitud de recuperación.

### 👥 Público objetivo

- **Estudiantes:** consultan objetos encontrados, revisan su ubicación aproximada, gestionan su perfil y envían solicitudes.
- **Personal administrativo:** registra objetos, actualiza publicaciones y revisa solicitudes de recuperación.

> [!IMPORTANT]
> **Alcance actual:** las cuentas reales usan Firebase Authentication y Cloud Firestore para perfiles, publicaciones y solicitudes. El modo demo usa datos locales y no los comparte entre dispositivos. Las fotos remotas pequeñas se guardan en Firestore.

---

## ✨ Funcionalidades

<table>
<tr>
<td width="50%" valign="top">

### 🎓 Módulo estudiante

- ✅ Bienvenida, registro e inicio de sesión con correo institucional; también hay acceso demo para desarrollo.
- ✅ Consulta y edición del perfil propio.
- ✅ Consulta de objetos encontrados.
- ✅ Búsqueda por texto, categorías y fechas.
- ✅ Visualización de fotografías y detalles de objetos.
- ✅ Consulta del mapa del campus agrupado por edificios.
- ✅ Lista de objetos al seleccionar un edificio.
- ✅ Envío y seguimiento de solicitudes de recuperación; notificaciones de su resolución.
- ✅ Selección de tema claro, oscuro o del sistema.

</td>
<td width="50%" valign="top">

### 🛠️ Módulo administración

- ✅ Panel con resumen de publicaciones por estado.
- ✅ Registro de objetos con nombre, descripción, categoría y fecha.
- ✅ Selección de edificio y ubicación del objeto en el campus.
- ✅ Fotografías desde cámara o galería.
- ✅ Edición y eliminación de publicaciones.
- ✅ Actualización de estados de los objetos.
- ✅ Revisión, aprobación y rechazo de solicitudes.

</td>
</tr>
</table>

### 🏗️ Arquitectura del proyecto

```text
Interfaz / Views (Flutter)
        │ eventos + escucha de cambios
        ▼
ViewModels (ChangeNotifier)
        │ operaciones sobre datos
        ▼
Repositories
        │ lectura y escritura
        ▼
Services (Firebase / SharedPreferences / imágenes)
```

```text
lib/
├── app/           # Rutas, tema e inicialización de dependencias
├── demo/          # Publicaciones iniciales de ejemplo
├── models/        # Objeto, pabellón, solicitud y perfil
├── views/         # Pantallas estudiante, administrador, acceso y widgets
├── viewmodels/    # Estado y lógica de la interfaz
├── repositories/  # Contratos y acceso a Firestore o datos locales
└── services/      # Firebase, persistencia local y fotografías
```

## 📱 Pantallas

Las pantallas usan datos remotos para las cuentas reales y datos locales para
el modo demo. Las capturas disponibles provienen del emulador Android y no
muestran información personal.

| Pantalla | Función principal |
|:--|:--|
| Bienvenida | Presenta UFind y dirige a ingreso o registro. |
| Ingreso y registro | Valida el correo institucional; en desarrollo ofrece acceso demo de estudiante y administrador. |
| Completar perfil | Solicita los datos necesarios al crear una cuenta real. |
| Inicio del estudiante | Muestra accesos rápidos y las publicaciones recientes. |
| Objetos encontrados | Lista publicaciones con búsqueda por nombre y filtros de categoría y fecha. |
| Detalle del objeto | Muestra foto, estado, descripción, fecha y ubicación; permite ir al mapa o reclamar un objeto disponible. |
| Mapa del campus y detalle de ubicación | Ubica edificios y publicaciones; permite abrir el objeto correspondiente. |
| Formulario de reclamo | Recibe la prueba de propiedad y una foto opcional. |
| Mis solicitudes y notificaciones | Muestra el estado de los reclamos propios y avisa cuando se resuelven. |
| Mi perfil y editar perfil | Consulta y actualiza los datos y la foto de la cuenta. |
| Panel administrativo | Resume publicaciones por estado y abre las funciones de gestión. |
| Registrar o editar objeto | Captura los datos, la foto y la ubicación de una publicación. |
| Gestionar publicaciones | Busca, edita, cambia el estado o elimina objetos. |
| Solicitudes recibidas | Permite revisar, aprobar o rechazar reclamos. |

### Capturas disponibles

| Panel administrativo | Registrar objeto | Gestionar publicaciones |
|:--:|:--:|:--:|
| <img src="docs/readme/admin-inicio.png" width="220" alt="Panel administrativo de UFind" /> | <img src="docs/readme/formulario-admin.png" width="220" alt="Formulario para registrar un objeto" /> | <img src="docs/readme/gestion-publicaciones.png" width="220" alt="Gestión de publicaciones" /> |

Las demás pantallas se describen en la tabla. Esta galería incluye únicamente
las capturas disponibles y aptas para compartir.

## 🧭 Flujo de navegación

```mermaid
flowchart TD
    A[Bienvenida] --> B[Ingreso]
    A --> C[Registro]
    C --> D[Completar perfil]
    B --> D
    B --> E{Rol}
    D --> E
    E -->|Estudiante| F[Inicio]
    E -->|Administrador| G[Panel administrativo]
    F --> H[Objetos encontrados]
    F --> I[Mapa]
    F --> J[Mis solicitudes]
    F --> K[Mi perfil]
    H --> L[Detalle del objeto]
    I --> L
    L --> M[Formulario de reclamo]
    M --> J
    J --> N[Notificaciones]
    K --> O[Editar perfil]
    G --> P[Registrar objeto]
    G --> Q[Gestionar publicaciones]
    G --> R[Solicitudes recibidas]
    Q --> P
```

Las rutas protegidas envían al estudiante a `/inicio` y al administrador a
`/admin`. En una sesión real, las publicaciones, los perfiles y las
solicitudes se consultan en Firestore; en el modo demo se usan los
repositorios locales.

## 🧰 Tecnologías utilizadas

| Tecnología o servicio | Uso en el proyecto |
|:--|:--|
| Flutter y Dart | Interfaz móvil, navegación y lógica de presentación. |
| Firebase Authentication | Registro, inicio de sesión y UID de las cuentas reales. |
| Cloud Firestore | Publicaciones, perfiles, reclamos, notificaciones y fotografías remotas pequeñas. |
| SharedPreferences | Persistencia de datos del modo demo y preferencias de tema. |
| `flutter_map` y `latlong2` | Mapa del campus, ubicaciones y marcadores. |
| `image_picker` y `path_provider` | Selección de fotografías y manejo de archivos locales. |
| Firebase Storage | Dependencia presente para compatibilidad con rutas `gs://`; el flujo actual de fotos pequeñas usa Firestore. |

## 🚀 Cómo ejecutar el proyecto

1. Abrir la carpeta raíz del repositorio en Android Studio.
2. Conectar un dispositivo Android o iniciar un emulador.
3. Ejecutar en la terminal:

```cmd
flutter pub get
flutter run
```

La configuración de Firebase para Android está en
`android/app/google-services.json` y `lib/firebase_options.dart`.
El modo demo está disponible en compilaciones de desarrollo desde la
pantalla de ingreso. Para comprobar la sincronización entre dispositivos,
usar una cuenta real con acceso a Firestore.

<div align="center">

### 🧡 UFind

**Una forma más organizada de conectar objetos encontrados con sus propietarios.**

*Proyecto académico · Programación Móvil · Universidad de Lima*

</div>

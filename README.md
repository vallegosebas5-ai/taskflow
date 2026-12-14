# TaskFlow

Aplicación de gestión de tareas hecha en **Flutter** para **Android** (también compila para iOS, web y escritorio).

## Funciones

- **Tareas:** crear, editar y eliminar (con «Deshacer»). Cada tarea tiene título, descripción, fecha límite y prioridad (alta, media o baja).
- **Lista:** ordenada por fecha límite, con filtros *Todas / Pendientes / Completadas* y una casilla para marcar la tarea como completada.
- **Favoritas (SQLite):** la estrella de cada tarea la guarda en la tabla `favorites` de la base local `taskflow.db`. Se conserva al cerrar y abrir la app, y el botón ★ de la barra muestra solo las favoritas.
- **Mapa (OpenStreetMap):** cada tarea puede tener una ubicación. Se elige tocando el mapa o con «Usar mi ubicación». La pantalla *Mapa de tareas* muestra un marcador por tarea, con el color de su prioridad (gris si está completada); al tocarlo se abre el detalle. La atribución «© OpenStreetMap contributors» se ve siempre.
- **Foto (Cloudinary):** desde el formulario se elige una foto de la galería o se toma con la cámara. Se sube a Cloudinary con un *upload preset* sin firma y se muestra en el detalle de la tarea.
- **Detalle de la tarea:** datos, foto, mapa pequeño con la ubicación, estrella de favorita y botón para editar.

## Requisitos

| Herramienta | Versión |
|---|---|
| Flutter | **3.50 o superior** (Dart 3.14). Se comprueba con `flutter --version`; si es más antiguo, `flutter upgrade` |
| Android SDK | el que instala Android Studio (minSdk: el de Flutter) |

> El proyecto usa `material_ui`, el paquete oficial de Material de Flutter (`import 'package:material_ui/material_ui.dart'`). Por eso necesita Flutter 3.50 o superior.

## Cómo ejecutarlo

```bash
git clone https://github.com/vallegosebas5-ai/taskflow.git
cd taskflow
flutter pub get
flutter run --dart-define-from-file=cloudinary.json  # con fotos (recomendado)
flutter run                                          # sin fotos
```

### Cloudinary (fotos)

El archivo **`cloudinary.json` ya viene en el repositorio** con la cuenta del equipo, así que no hay que configurar nada: basta con ejecutar `flutter run --dart-define-from-file=cloudinary.json`.

```json
{
  "CLOUDINARY_CLOUD_NAME": "dmaohtuus",
  "CLOUDINARY_UPLOAD_PRESET": "TaskFlow",
  "CLOUDINARY_FOLDER": "taskflow"
}
```

- Estos datos **no son secretos**: el *cloud name* y un *upload preset* **sin firma (Unsigned)** también quedan dentro del APK. El **API Key** y el **API Secret** de Cloudinary **nunca** se ponen en la app ni en el repositorio.
- Para usar otra cuenta: crear una cuenta gratuita en <https://cloudinary.com>, copiar el *cloud name* del Dashboard, crear en *Settings → Upload → Upload presets* un preset con **Signing mode: Unsigned** y cambiar esos valores en `cloudinary.json`.
- Si se ejecuta sin `--dart-define-from-file`, la app funciona igual pero los botones de foto quedan desactivados y se muestra un aviso.

Las fotos quedan en *Media Library → carpeta `taskflow`*.

### Permisos

- **Android** (`android/app/src/main/AndroidManifest.xml`): `INTERNET` (mapa y fotos) y `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION` (botón «Usar mi ubicación»). La galería y la cámara usan el selector del sistema y no necesitan permisos extra.
- **iOS** (`ios/Runner/Info.plist`): textos de permiso para ubicación, fotos y cámara.

## Estructura

```
lib/
├── main.dart                      # Punto de entrada, tema y Provider
├── router.dart                    # Rutas (go_router)
├── config/app_config.dart         # Datos de Cloudinary (dart-define) y de OSM
├── models/task.dart               # Modelo Task (+ ubicación y foto) y prioridad
├── repositories/
│   ├── task_repository.dart       # Interfaz TaskRepository (abstracta)
│   ├── local_task_repository.dart # TaskRepository sobre almacenamiento local
│   └── favorites_repository.dart  # Favoritas en SQLite (tabla favorites)
├── viewmodels/
│   └── task_list_view_model.dart  # ChangeNotifier: lista, filtros, favoritas
├── services/
│   ├── task_storage.dart          # Tareas en shared_preferences (JSON)
│   ├── cloudinary_service.dart    # Subida de fotos (preset sin firma)
│   └── location_service.dart      # Ubicación actual con permisos
└── views/
    ├── home_screen.dart           # Lista, filtros, favoritas
    ├── login_screen.dart          # Inicio de sesión
    ├── task_form_screen.dart      # Crear/editar (ubicación y foto)
    ├── task_detail_screen.dart    # Detalle de la tarea
    ├── task_map_screen.dart       # Mapa con marcadores
    ├── location_picker_screen.dart# Elegir ubicación en el mapa
    └── widgets/                   # task_tile, task_photo, osm_layers

Rutas: `/login`, `/` (lista), `/tarea/nueva`, `/tarea/:id` (detalle) y `/mapa`.
test/                              # Pruebas (ver abajo)
```

## Pruebas

```bash
flutter analyze
flutter test
```

| Archivo | Qué prueba |
|---|---|
| `test/models/task_test.dart` | JSON con ubicación y foto, tareas antiguas sin esos campos, `copyWith` |
| `test/services/task_storage_test.dart` | Guardar y cargar tareas; datos dañados no cierran la app |
| `test/services/cloudinary_service_test.dart` | Subida sin firma (sin `api_key` ni `signature`), errores, sin conexión, sin configuración |
| `test/repositories/favorites_repository_test.dart` | SQLite real (FFI): agregar, quitar, no duplicar, **persistir al cerrar y reabrir** |
| `test/screens/home_screen_test.dart` | Orden por fecha, filtros, completar, eliminar con «Deshacer», crear, abrir detalle |
| `test/screens/task_form_screen_test.dart` | Validación del título, guardar y editar |
| `test/widgets/home_favorites_test.dart` | Estrella, filtro de favoritas, borrar o restaurar la favorita |
| `test/widgets/task_map_screen_test.dart` | Un marcador por tarea con ubicación, atribución visible, tocar marcador → detalle |
| `test/widgets/task_detail_screen_test.dart` | Datos, foto, ubicación y estrella en el detalle |
| `test/widgets/task_form_photo_test.dart` | Subir foto, error de Cloudinary, botones sin configuración, quitar ubicación |
| `test/widget_test.dart` | La app arranca |

En las pruebas no se usa internet: Cloudinary se simula con `MockClient` y el mapa se dibuja sin descargar teselas (`loadTiles: false`). GitHub Actions (`.github/workflows/flutter.yml`) corre `flutter analyze` y `flutter test` en cada push y pull request.

## Equipo y organización

Tablero de Trello: **TaskFlow** (listas Pendiente → En proceso → En revisión → Terminado). Cada tarjeta se entrega con un PR desde su rama `feature/...`.

| Integrante | Tarjetas |
|---|---|
| Sebastian Vallejos | Proyecto y repositorio, estructura MVVM y `go_router`, autenticación con Firebase, `shared_preferences`, validaciones |
| Daniela Flores | Pantalla principal, formulario, tareas en Firestore, completar/eliminar/filtrar |
| Romina Poma Matias | Favoritas en SQLite (`feature/sqlite-favoritos`), mapa OSM y Cloudinary (`feature/mapa-cloudinary`), pruebas, corrección de errores y README (`feature/pruebas-readme`) |

## Créditos

- Mapas: © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), mostrados con [flutter_map](https://pub.dev/packages/flutter_map). Se respeta la [política de uso de teselas](https://operations.osmfoundation.org/policies/tiles/), con un `userAgentPackageName` que identifica la app.
- Fotos: [Cloudinary](https://cloudinary.com) (plan gratuito).
- Base local: [sqflite](https://pub.dev/packages/sqflite).

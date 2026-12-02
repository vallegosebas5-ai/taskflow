# TaskFlow

Aplicación de gestión de tareas desarrollada en Flutter.

## Funcionalidades

- Crear, editar y eliminar tareas (con opción de deshacer).
- Cada tarea tiene título, descripción, fecha límite y prioridad (alta, media o baja).
- Lista ordenada por fecha límite.
- Filtro por estado: todas, pendientes o completadas.
- Marcar tareas como completadas con una casilla.
- Color según la prioridad (rojo = alta, naranja = media, verde = baja).
- Las tareas se guardan en el dispositivo (`shared_preferences`), en formato JSON.

## Estructura

```
lib/
├── main.dart                   # Punto de entrada (TaskFlowApp)
├── models/
│   └── task.dart               # Modelo Task + enum Priority, toJson/fromJson
├── screens/
│   ├── home_screen.dart        # Lista, filtros y botón para agregar
│   └── task_form_screen.dart   # Formulario de creación/edición
├── services/
│   └── task_storage.dart       # Persistencia local
└── widgets/
    └── task_tile.dart          # Elemento de la lista de tareas
```

## Cómo ejecutar

```bash
flutter pub get
flutter run
```

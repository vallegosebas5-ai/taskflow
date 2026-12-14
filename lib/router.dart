import 'package:go_router/go_router.dart';

import 'models/task.dart';
import 'views/home_screen.dart';
import 'views/login_screen.dart';
import 'views/task_detail_screen.dart';
import 'views/task_form_screen.dart';
import 'views/task_map_screen.dart';

/// Rutas de la app.
///
///  - `/login`        inicio de sesión
///  - `/`             lista de tareas
///  - `/tarea/nueva`  formulario (con `extra: Task` edita esa tarea)
///  - `/tarea/:id`    detalle
///  - `/mapa`         mapa de tareas
///
/// `/tarea/nueva` va antes que `/tarea/:id` para que "nueva" no se
/// confunda con un id.
GoRouter createRouter({String initialLocation = '/'}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/tarea/nueva',
        builder: (context, state) {
          final extra = state.extra;
          return TaskFormScreen(task: extra is Task ? extra : null);
        },
      ),
      GoRoute(
        path: '/tarea/:id',
        builder: (context, state) =>
            TaskDetailScreen(taskId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/mapa',
        builder: (context, state) => const TaskMapScreen(),
      ),
    ],
  );
}

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:taskflow/models/task.dart';
import 'package:taskflow/repositories/local_task_repository.dart';
import 'package:taskflow/viewmodels/task_list_view_model.dart';

import 'in_memory_favorites_repository.dart';

/// Muestra una sola pantalla con su ViewModel y un router mínimo.
///
/// [routes] agrega rutas extra (por ejemplo, para comprobar a dónde navega
/// la pantalla). Devuelve el ViewModel ya cargado con [tasks].
Future<TaskListViewModel> pumpScreen(
  WidgetTester tester, {
  required Widget screen,
  List<Task> tasks = const [],
  InMemoryFavoritesRepository? favorites,
  List<GoRoute> routes = const [],
}) async {
  final repository = LocalTaskRepository();
  for (final task in tasks) {
    await repository.addTask(task);
  }
  final viewModel = TaskListViewModel(
    taskRepository: repository,
    favoritesRepository: favorites ?? InMemoryFavoritesRepository(),
  );
  await viewModel.load();

  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => screen),
      ...routes,
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: viewModel,
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return viewModel;
}

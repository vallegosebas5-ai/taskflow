import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'repositories/favorites_repository.dart';
import 'repositories/local_task_repository.dart';
import 'repositories/task_repository.dart';
import 'router.dart';
import 'viewmodels/task_list_view_model.dart';

void main() {
  runApp(const TaskFlowApp());
}

class TaskFlowApp extends StatefulWidget {
  /// Los repositorios solo se pasan en las pruebas.
  final TaskRepository? taskRepository;
  final FavoritesRepository? favoritesRepository;

  const TaskFlowApp({super.key, this.taskRepository, this.favoritesRepository});

  @override
  State<TaskFlowApp> createState() => _TaskFlowAppState();
}

class _TaskFlowAppState extends State<TaskFlowApp> {
  late final TaskListViewModel _taskListViewModel;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _taskListViewModel = TaskListViewModel(
      taskRepository: widget.taskRepository ?? LocalTaskRepository(),
      favoritesRepository:
          widget.favoritesRepository ?? SqliteFavoritesRepository(),
    )..load();
    _router = createRouter();
  }

  @override
  void dispose() {
    _router.dispose();
    _taskListViewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _taskListViewModel,
      child: MaterialApp.router(
        title: 'TaskFlow',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
          useMaterial3: true,
        ),
        routerConfig: _router,
      ),
    );
  }
}

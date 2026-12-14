import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/task.dart';
import '../viewmodels/task_list_view_model.dart';
import 'widgets/task_tile.dart';

/// Pantalla principal: lista de tareas ordenada por fecha con filtros.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final TaskListViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = context.read<TaskListViewModel>();
    _viewModel.addListener(_showPendingError);
    WidgetsBinding.instance.addPostFrameCallback((_) => _showPendingError());
  }

  @override
  void dispose() {
    _viewModel.removeListener(_showPendingError);
    super.dispose();
  }

  /// Muestra en un SnackBar el error que haya dejado el ViewModel.
  void _showPendingError() {
    final message = _viewModel.error;
    if (message == null || !mounted) return;
    _viewModel.clearError();
    _showMessage(message);
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openNewTask() async {
    final result = await context.push<Task>('/tarea/nueva');
    if (result != null) await _viewModel.addTask(result);
  }

  Future<void> _openDetail(Task task) async {
    await context.push('/tarea/${task.id}');
    // La estrella pudo cambiar dentro del detalle.
    await _viewModel.reloadFavorites();
  }

  Future<void> _deleteTask(Task task) async {
    final deletion = _viewModel.deleteTask(task);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Tarea "${task.title}" eliminada'),
          action: SnackBarAction(
            label: 'Deshacer',
            onPressed: _viewModel.undoDelete,
          ),
        ),
      );
    await deletion;
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TaskListViewModel>();
    final tasks = viewModel.visibleTasks;

    return Scaffold(
      appBar: AppBar(
        title: const Text('TaskFlow'),
        actions: [
          IconButton(
            icon: const Icon(Icons.map_outlined),
            tooltip: 'Ver mapa',
            onPressed: () => context.push('/mapa'),
          ),
          IconButton(
            icon: Icon(viewModel.onlyFavorites ? Icons.star : Icons.star_border),
            tooltip:
                viewModel.onlyFavorites ? 'Ver todas' : 'Ver solo favoritas',
            onPressed: viewModel.toggleOnlyFavorites,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SegmentedButton<TaskFilter>(
              segments: TaskFilter.values
                  .map((f) => ButtonSegment<TaskFilter>(
                        value: f,
                        label: Text(f.label),
                      ))
                  .toList(),
              selected: {viewModel.filter},
              onSelectionChanged: (selection) =>
                  viewModel.setFilter(selection.first),
            ),
          ),
          Expanded(
            child: viewModel.loading
                ? const Center(child: CircularProgressIndicator())
                : tasks.isEmpty
                    ? Center(
                        child: Text(
                          viewModel.onlyFavorites
                              ? 'No hay tareas favoritas'
                              : 'No hay tareas',
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 88),
                        itemCount: tasks.length,
                        itemBuilder: (context, index) {
                          final task = tasks[index];
                          return TaskTile(
                            key: ValueKey(task.id),
                            task: task,
                            onToggle: (value) =>
                                viewModel.setCompleted(task, value),
                            onDelete: () => _deleteTask(task),
                            onTap: () => _openDetail(task),
                            isFavorite: viewModel.isFavorite(task.id),
                            onToggleFavorite: () =>
                                viewModel.toggleFavorite(task.id),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openNewTask,
        tooltip: 'Agregar tarea',
        child: const Icon(Icons.add),
      ),
    );
  }
}

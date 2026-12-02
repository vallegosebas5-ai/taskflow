import 'package:material_ui/material_ui.dart';

import '../models/task.dart';
import '../services/task_storage.dart';
import '../widgets/task_tile.dart';
import 'task_form_screen.dart';

enum TaskFilter { todas, pendientes, completadas }

extension TaskFilterLabel on TaskFilter {
  String get label {
    switch (this) {
      case TaskFilter.todas:
        return 'Todas';
      case TaskFilter.pendientes:
        return 'Pendientes';
      case TaskFilter.completadas:
        return 'Completadas';
    }
  }
}

/// Pantalla principal: lista de tareas ordenada por fecha con filtros.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _storage = TaskStorage();
  List<Task> _tasks = [];
  TaskFilter _filter = TaskFilter.todas;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    final tasks = await _storage.loadTasks();
    if (!mounted) return;
    setState(() {
      _tasks = tasks;
      _loading = false;
    });
  }

  void _updateTasks(List<Task> tasks) {
    setState(() => _tasks = tasks);
    _storage.saveTasks(tasks);
  }

  List<Task> get _visibleTasks {
    final filtered = _tasks.where((t) {
      switch (_filter) {
        case TaskFilter.todas:
          return true;
        case TaskFilter.pendientes:
          return !t.completed;
        case TaskFilter.completadas:
          return t.completed;
      }
    }).toList();
    filtered.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return filtered;
  }

  Future<void> _openForm([Task? task]) async {
    final result = await Navigator.of(context).push<Task>(
      MaterialPageRoute(builder: (_) => TaskFormScreen(task: task)),
    );
    if (result == null) return;

    if (task == null) {
      _updateTasks([..._tasks, result]);
    } else {
      _updateTasks(_tasks.map((t) => t.id == result.id ? result : t).toList());
    }
  }

  void _toggleTask(Task task, bool completed) {
    _updateTasks(
      _tasks
          .map((t) => t.id == task.id ? t.copyWith(completed: completed) : t)
          .toList(),
    );
  }

  void _deleteTask(Task task) {
    final previous = List<Task>.from(_tasks);
    _updateTasks(_tasks.where((t) => t.id != task.id).toList());

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Tarea "${task.title}" eliminada'),
          action: SnackBarAction(
            label: 'Deshacer',
            onPressed: () => _updateTasks(previous),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final tasks = _visibleTasks;

    return Scaffold(
      appBar: AppBar(
        title: const Text('TaskFlow'),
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
              selected: {_filter},
              onSelectionChanged: (selection) =>
                  setState(() => _filter = selection.first),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : tasks.isEmpty
                    ? const Center(child: Text('No hay tareas'))
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 88),
                        itemCount: tasks.length,
                        itemBuilder: (context, index) {
                          final task = tasks[index];
                          return TaskTile(
                            key: ValueKey(task.id),
                            task: task,
                            onToggle: (value) => _toggleTask(task, value),
                            onDelete: () => _deleteTask(task),
                            onTap: () => _openForm(task),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        tooltip: 'Agregar tarea',
        child: const Icon(Icons.add),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../models/task.dart';
import '../repositories/favorites_repository.dart';
import '../services/task_storage.dart';
import '../widgets/task_tile.dart';
import 'task_detail_screen.dart';
import 'task_form_screen.dart';
import 'task_map_screen.dart';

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
  /// Repositorio de favoritas. Si no se pasa, se usa SQLite.
  /// Las pruebas pasan uno en memoria.
  final FavoritesRepository? favoritesRepository;

  const HomeScreen({super.key, this.favoritesRepository});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _storage = TaskStorage();
  late final FavoritesRepository _favorites;
  List<Task> _tasks = [];
  Set<String> _favoriteIds = {};
  TaskFilter _filter = TaskFilter.todas;
  bool _onlyFavorites = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _favorites = widget.favoritesRepository ?? SqliteFavoritesRepository();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    final tasks = await _storage.loadTasks();
    var favoriteIds = <String>{};
    try {
      favoriteIds = await _favorites.getFavoriteIds();
    } catch (_) {
      // Si la base local falla, la lista se muestra igual, sin estrellas.
      _showMessage('No se pudieron cargar las favoritas');
    }
    if (!mounted) return;
    setState(() {
      _tasks = tasks;
      _favoriteIds = favoriteIds;
      _loading = false;
    });
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _toggleFavorite(Task task) async {
    final wasFavorite = _favoriteIds.contains(task.id);
    // Se actualiza la pantalla al instante y luego se guarda en SQLite.
    setState(() {
      wasFavorite ? _favoriteIds.remove(task.id) : _favoriteIds.add(task.id);
    });
    try {
      if (wasFavorite) {
        await _favorites.removeFavorite(task.id);
      } else {
        await _favorites.addFavorite(task.id);
      }
    } catch (_) {
      // Si no se pudo guardar, se deshace el cambio en pantalla.
      if (!mounted) return;
      setState(() {
        wasFavorite ? _favoriteIds.add(task.id) : _favoriteIds.remove(task.id);
      });
      _showMessage('No se pudo guardar la favorita');
    }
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
    }).where((t) => !_onlyFavorites || _favoriteIds.contains(t.id)).toList();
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

  /// Abre el detalle; si ahí se editó la tarea, se guarda el cambio.
  Future<void> _openDetail(Task task) async {
    final result = await Navigator.of(context).push<Task>(
      MaterialPageRoute(
        builder: (_) =>
            TaskDetailScreen(task: task, favoritesRepository: _favorites),
      ),
    );
    if (result != null) {
      _updateTasks(_tasks.map((t) => t.id == result.id ? result : t).toList());
    }
    // La estrella pudo cambiar dentro del detalle.
    try {
      final ids = await _favorites.getFavoriteIds();
      if (mounted) setState(() => _favoriteIds = ids);
    } catch (_) {}
  }

  void _openMap() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TaskMapScreen(
          tasks: () => _tasks,
          onOpenTask: _openDetail,
        ),
      ),
    );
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
    final wasFavorite = _favoriteIds.contains(task.id);
    _updateTasks(_tasks.where((t) => t.id != task.id).toList());
    if (wasFavorite) {
      // Una tarea borrada no debe quedar en la tabla de favoritas.
      setState(() => _favoriteIds.remove(task.id));
      _favorites.removeFavorite(task.id).catchError((_) {});
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Tarea "${task.title}" eliminada'),
          action: SnackBarAction(
            label: 'Deshacer',
            onPressed: () {
              _updateTasks(previous);
              if (wasFavorite) {
                setState(() => _favoriteIds.add(task.id));
                _favorites.addFavorite(task.id).catchError((_) {});
              }
            },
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
        actions: [
          IconButton(
            icon: const Icon(Icons.map_outlined),
            tooltip: 'Ver mapa',
            onPressed: _openMap,
          ),
          IconButton(
            icon: Icon(_onlyFavorites ? Icons.star : Icons.star_border),
            tooltip: _onlyFavorites ? 'Ver todas' : 'Ver solo favoritas',
            onPressed: () => setState(() => _onlyFavorites = !_onlyFavorites),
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
              selected: {_filter},
              onSelectionChanged: (selection) =>
                  setState(() => _filter = selection.first),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : tasks.isEmpty
                    ? Center(
                        child: Text(
                          _onlyFavorites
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
                            onToggle: (value) => _toggleTask(task, value),
                            onDelete: () => _deleteTask(task),
                            onTap: () => _openDetail(task),
                            isFavorite: _favoriteIds.contains(task.id),
                            onToggleFavorite: () => _toggleFavorite(task),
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

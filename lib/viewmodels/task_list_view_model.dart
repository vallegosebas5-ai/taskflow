import 'package:flutter/foundation.dart';

import '../models/task.dart';
import '../repositories/favorites_repository.dart';
import '../repositories/task_repository.dart';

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

/// Estado y lógica de la lista de tareas (pantallas de lista, detalle y mapa).
///
/// Los cambios se ven al instante en pantalla y después se guardan; si el
/// guardado falla, se deshace el cambio y se deja un mensaje en [error]
/// para que la vista lo muestre.
class TaskListViewModel extends ChangeNotifier {
  final TaskRepository _tasksRepository;
  final FavoritesRepository _favoritesRepository;

  TaskListViewModel({
    required TaskRepository taskRepository,
    required this._favoritesRepository,
  }) : _tasksRepository = taskRepository;

  List<Task> _tasks = [];
  Set<String> _favoriteIds = {};
  TaskFilter _filter = TaskFilter.todas;
  bool _onlyFavorites = false;
  bool _loading = true;
  String? _error;

  Task? _lastDeleted;
  bool _lastDeletedWasFavorite = false;

  List<Task> get tasks => List.unmodifiable(_tasks);
  Set<String> get favoriteIds => Set.unmodifiable(_favoriteIds);
  TaskFilter get filter => _filter;
  bool get onlyFavorites => _onlyFavorites;
  bool get loading => _loading;

  /// Último mensaje de error (en español) pendiente de mostrar.
  String? get error => _error;

  bool isFavorite(String taskId) => _favoriteIds.contains(taskId);

  Task? taskById(String id) {
    for (final task in _tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  /// Tareas con el filtro aplicado, ordenadas por fecha límite.
  List<Task> get visibleTasks {
    final visible = _tasks.where((t) {
      switch (_filter) {
        case TaskFilter.todas:
          return true;
        case TaskFilter.pendientes:
          return !t.completed;
        case TaskFilter.completadas:
          return t.completed;
      }
    }).where((t) => !_onlyFavorites || _favoriteIds.contains(t.id)).toList();
    visible.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return visible;
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
  }

  void _fail(String message) {
    _error = message;
    notifyListeners();
  }

  void setFilter(TaskFilter filter) {
    _filter = filter;
    notifyListeners();
  }

  void toggleOnlyFavorites() {
    _onlyFavorites = !_onlyFavorites;
    notifyListeners();
  }

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    try {
      _tasks = await _tasksRepository.getTasks();
    } catch (_) {
      _tasks = [];
      _error = 'No se pudieron cargar las tareas';
    }
    try {
      _favoriteIds = await _favoritesRepository.getFavoriteIds();
    } catch (_) {
      // Si la base local falla, la lista se muestra igual, sin estrellas.
      _favoriteIds = {};
      _error ??= 'No se pudieron cargar las favoritas';
    }
    _loading = false;
    notifyListeners();
  }

  /// Recarga solo las favoritas (por si cambiaron fuera de este ViewModel).
  Future<void> reloadFavorites() async {
    try {
      _favoriteIds = await _favoritesRepository.getFavoriteIds();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> addTask(Task task) async {
    _tasks = [..._tasks, task];
    notifyListeners();
    try {
      await _tasksRepository.addTask(task);
    } catch (_) {
      _tasks = _tasks.where((t) => t.id != task.id).toList();
      _fail('No se pudo guardar la tarea');
    }
  }

  Future<void> updateTask(Task task) async {
    final previous = _tasks;
    _tasks = _tasks.map((t) => t.id == task.id ? task : t).toList();
    notifyListeners();
    try {
      await _tasksRepository.updateTask(task);
    } catch (_) {
      _tasks = previous;
      _fail('No se pudo guardar el cambio');
    }
  }

  Future<void> setCompleted(Task task, bool completed) =>
      updateTask(task.copyWith(completed: completed));

  Future<void> deleteTask(Task task) async {
    final previous = _tasks;
    _lastDeleted = task;
    _lastDeletedWasFavorite = _favoriteIds.contains(task.id);
    _tasks = _tasks.where((t) => t.id != task.id).toList();
    _favoriteIds = {..._favoriteIds}..remove(task.id);
    notifyListeners();
    try {
      await _tasksRepository.deleteTask(task.id);
    } catch (_) {
      _tasks = previous;
      if (_lastDeletedWasFavorite) _favoriteIds = {..._favoriteIds, task.id};
      _lastDeleted = null;
      _fail('No se pudo eliminar la tarea');
      return;
    }
    if (_lastDeletedWasFavorite) {
      // Una tarea borrada no debe quedar en la tabla de favoritas.
      try {
        await _favoritesRepository.removeFavorite(task.id);
      } catch (_) {}
    }
  }

  /// Devuelve la última tarea eliminada (acción "Deshacer").
  Future<void> undoDelete() async {
    final task = _lastDeleted;
    if (task == null) return;
    final wasFavorite = _lastDeletedWasFavorite;
    _lastDeleted = null;
    await addTask(task);
    if (wasFavorite) {
      _favoriteIds = {..._favoriteIds, task.id};
      notifyListeners();
      try {
        await _favoritesRepository.addFavorite(task.id);
      } catch (_) {}
    }
  }

  Future<void> toggleFavorite(String taskId) async {
    final wasFavorite = _favoriteIds.contains(taskId);
    _favoriteIds = wasFavorite
        ? ({..._favoriteIds}..remove(taskId))
        : {..._favoriteIds, taskId};
    notifyListeners();
    try {
      if (wasFavorite) {
        await _favoritesRepository.removeFavorite(taskId);
      } else {
        await _favoritesRepository.addFavorite(taskId);
      }
    } catch (_) {
      // Si no se pudo guardar, se deshace el cambio en pantalla.
      _favoriteIds = wasFavorite
          ? {..._favoriteIds, taskId}
          : ({..._favoriteIds}..remove(taskId));
      _fail('No se pudo guardar la favorita');
    }
  }
}

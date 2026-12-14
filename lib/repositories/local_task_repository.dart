import '../models/task.dart';
import '../services/task_storage.dart';
import 'task_repository.dart';

/// Implementación de [TaskRepository] sobre el almacenamiento local
/// (shared_preferences, a través de [TaskStorage]).
class LocalTaskRepository implements TaskRepository {
  final TaskStorage _storage;

  LocalTaskRepository({TaskStorage? storage})
      : _storage = storage ?? TaskStorage();

  @override
  Future<List<Task>> getTasks() => _storage.loadTasks();

  @override
  Future<void> addTask(Task task) async {
    final tasks = await _storage.loadTasks();
    await _storage.saveTasks([...tasks, task]);
  }

  @override
  Future<void> updateTask(Task task) async {
    final tasks = await _storage.loadTasks();
    await _storage.saveTasks(
      tasks.map((t) => t.id == task.id ? task : t).toList(),
    );
  }

  @override
  Future<void> deleteTask(String taskId) async {
    final tasks = await _storage.loadTasks();
    await _storage.saveTasks(tasks.where((t) => t.id != taskId).toList());
  }
}

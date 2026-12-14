import '../models/task.dart';

/// Acceso a las tareas del usuario.
///
/// Es una interfaz para que los ViewModels no dependan de dónde se guardan
/// los datos. Hoy la app usa [LocalTaskRepository] (almacenamiento local);
/// la versión con Firestore se implementa extendiendo esta clase.
abstract class TaskRepository {
  /// Devuelve todas las tareas del usuario.
  Future<List<Task>> getTasks();

  /// Guarda una tarea nueva.
  Future<void> addTask(Task task);

  /// Reemplaza la tarea que tenga el mismo `id`.
  Future<void> updateTask(Task task);

  /// Borra la tarea con ese `id`. Si no existe, no hace nada.
  Future<void> deleteTask(String taskId);
}

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskflow/models/task.dart';
import 'package:taskflow/repositories/local_task_repository.dart';
import 'package:taskflow/repositories/task_repository.dart';
import 'package:taskflow/viewmodels/task_list_view_model.dart';

import '../helpers/in_memory_favorites_repository.dart';

/// Repositorio que siempre falla, para probar los mensajes de error.
class _FailingTaskRepository implements TaskRepository {
  @override
  Future<List<Task>> getTasks() async => throw Exception('sin acceso');
  @override
  Future<void> addTask(Task task) async => throw Exception('sin acceso');
  @override
  Future<void> updateTask(Task task) async => throw Exception('sin acceso');
  @override
  Future<void> deleteTask(String taskId) async => throw Exception('sin acceso');
}

void main() {
  final a = Task(id: 'a', title: 'A', dueDate: DateTime(2026, 12, 20));
  final b = Task(id: 'b', title: 'B', dueDate: DateTime(2026, 12, 10));

  setUp(() => SharedPreferences.setMockInitialValues({}));

  TaskListViewModel build({TaskRepository? tasks, Set<String>? favorites}) =>
      TaskListViewModel(
        taskRepository: tasks ?? LocalTaskRepository(),
        favoritesRepository: InMemoryFavoritesRepository(favorites),
      );

  test('agrega, ordena por fecha y filtra', () async {
    final vm = build();
    await vm.load();
    await vm.addTask(a);
    await vm.addTask(b);
    expect(vm.visibleTasks.map((t) => t.id), ['b', 'a']);

    await vm.setCompleted(a, true);
    vm.setFilter(TaskFilter.completadas);
    expect(vm.visibleTasks.map((t) => t.id), ['a']);
    expect((await LocalTaskRepository().getTasks()).length, 2);
  });

  test('eliminar y deshacer conserva la favorita', () async {
    final vm = build(favorites: {'a'});
    await vm.load();
    await vm.addTask(a);

    await vm.deleteTask(a);
    expect(vm.taskById('a'), isNull);
    expect(vm.isFavorite('a'), isFalse);

    await vm.undoDelete();
    expect(vm.taskById('a'), isNotNull);
    expect(vm.isFavorite('a'), isTrue);
  });

  test('si falla el guardado se deshace y se avisa en español', () async {
    final vm = build(tasks: _FailingTaskRepository());
    await vm.load();
    expect(vm.error, 'No se pudieron cargar las tareas');
    vm.clearError();

    await vm.addTask(a);
    expect(vm.tasks, isEmpty);
    expect(vm.error, 'No se pudo guardar la tarea');
  });
}

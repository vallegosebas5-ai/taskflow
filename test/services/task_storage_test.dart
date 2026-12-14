import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskflow/models/task.dart';
import 'package:taskflow/services/task_storage.dart';

void main() {
  final storage = TaskStorage();

  test('sin datos guardados devuelve una lista vacía', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await storage.loadTasks(), isEmpty);
  });

  test('guarda y vuelve a cargar las tareas', () async {
    SharedPreferences.setMockInitialValues({});
    final tasks = [
      Task(id: '1', title: 'Uno', dueDate: DateTime(2026, 12, 10)),
      Task(
        id: '2',
        title: 'Dos',
        dueDate: DateTime(2026, 12, 11),
        priority: Priority.alta,
        completed: true,
      ),
    ];

    await storage.saveTasks(tasks);
    final loaded = await storage.loadTasks();

    expect(loaded.map((t) => t.title), ['Uno', 'Dos']);
    expect(loaded[1].priority, Priority.alta);
    expect(loaded[1].completed, isTrue);
  });

  test('con datos dañados no se cae y devuelve una lista vacía', () async {
    SharedPreferences.setMockInitialValues({'tasks': '{esto no es json'});
    expect(await storage.loadTasks(), isEmpty);

    SharedPreferences.setMockInitialValues({'tasks': '{"no": "es lista"}'});
    expect(await storage.loadTasks(), isEmpty);
  });
}

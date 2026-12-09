import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskflow/models/task.dart';
import 'package:taskflow/screens/home_screen.dart';
import 'package:taskflow/screens/task_form_screen.dart';
import 'package:taskflow/services/task_storage.dart';

import '../helpers/in_memory_favorites_repository.dart';

final _pendiente = Task(
  id: '1',
  title: 'Estudiar',
  dueDate: DateTime(2026, 12, 15),
);
final _completada = Task(
  id: '2',
  title: 'Comprar pan',
  dueDate: DateTime(2026, 12, 9),
  completed: true,
);

Future<void> _pumpHome(WidgetTester tester, List<Task> tasks) async {
  SharedPreferences.setMockInitialValues({
    'tasks': jsonEncode(tasks.map((t) => t.toJson()).toList()),
  });
  await tester.pumpWidget(
    MaterialApp(
      home: HomeScreen(favoritesRepository: InMemoryFavoritesRepository()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sin tareas muestra "No hay tareas"', (tester) async {
    await _pumpHome(tester, []);
    expect(find.text('No hay tareas'), findsOneWidget);
  });

  testWidgets('ordena las tareas por fecha límite', (tester) async {
    await _pumpHome(tester, [_pendiente, _completada]);

    final first = tester.getTopLeft(find.text('Comprar pan')).dy;
    final second = tester.getTopLeft(find.text('Estudiar')).dy;
    expect(first, lessThan(second));
  });

  testWidgets('los filtros muestran pendientes y completadas', (tester) async {
    await _pumpHome(tester, [_pendiente, _completada]);

    await tester.tap(find.text('Pendientes'));
    await tester.pumpAndSettle();
    expect(find.text('Estudiar'), findsOneWidget);
    expect(find.text('Comprar pan'), findsNothing);

    await tester.tap(find.text('Completadas'));
    await tester.pumpAndSettle();
    expect(find.text('Estudiar'), findsNothing);
    expect(find.text('Comprar pan'), findsOneWidget);
  });

  testWidgets('marcar como completada se guarda', (tester) async {
    await _pumpHome(tester, [_pendiente]);

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();

    final saved = await TaskStorage().loadTasks();
    expect(saved.single.completed, isTrue);
  });

  testWidgets('eliminar quita la tarea y Deshacer la devuelve', (tester) async {
    await _pumpHome(tester, [_pendiente]);

    await tester.tap(find.byTooltip('Eliminar'));
    await tester.pumpAndSettle();
    expect(find.text('Estudiar'), findsNothing);
    expect(find.text('Tarea "Estudiar" eliminada'), findsOneWidget);
    expect(await TaskStorage().loadTasks(), isEmpty);

    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(find.text('Estudiar'), findsOneWidget);
    expect((await TaskStorage().loadTasks()).single.id, '1');
  });

  testWidgets('crear una tarea desde el botón +', (tester) async {
    await _pumpHome(tester, []);

    await tester.tap(find.byTooltip('Agregar tarea'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Nueva');
    await tester.scrollUntilVisible(
      find.text('Guardar'),
      200,
      scrollable: _formList(),
    );
    // Guardar es lo último del formulario: se baja hasta el final.
    await tester.drag(_formList(), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Nueva'), findsOneWidget);
    expect((await TaskStorage().loadTasks()).single.title, 'Nueva');
  });

  testWidgets('tocar una tarea abre su detalle', (tester) async {
    await _pumpHome(tester, [_pendiente]);

    await tester.tap(find.text('Estudiar'));
    await tester.pumpAndSettle();
    expect(find.text('Detalle de la tarea'), findsOneWidget);
  });
}

/// Lista con scroll del formulario (no la de la pantalla de atrás
/// ni la interna de los campos de texto).
Finder _formList() => find
    .descendant(
      of: find.byType(TaskFormScreen),
      matching: find.byType(Scrollable),
    )
    .first;

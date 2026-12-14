import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taskflow/models/task.dart';
import 'package:taskflow/screens/task_form_screen.dart';
import 'package:taskflow/services/cloudinary_service.dart';

Future<List<Task?>> _openForm(WidgetTester tester, {Task? task}) async {
  final results = <Task?>[];
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            results.add(
              await Navigator.of(context).push<Task>(
                MaterialPageRoute(
                  builder: (_) => TaskFormScreen(
                    task: task,
                    cloudinary: CloudinaryService(
                      cloudName: '',
                      uploadPreset: '',
                    ),
                  ),
                ),
              ),
            );
          },
          child: const Text('abrir'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return results;
}

Future<void> _tapSave(WidgetTester tester) async {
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
}

void main() {
  testWidgets('no deja guardar sin título', (tester) async {
    final results = await _openForm(tester);

    await tester.enterText(find.byType(TextFormField).first, '   ');
    await _tapSave(tester);

    expect(results, isEmpty);
    await tester.scrollUntilVisible(
      find.text('El título es obligatorio'),
      -200,
      scrollable: _formList(),
    );
    expect(find.text('El título es obligatorio'), findsOneWidget);
  });

  testWidgets('guarda título, descripción y prioridad sin espacios extra', (
    tester,
  ) async {
    final results = await _openForm(tester);

    await tester.enterText(find.byType(TextFormField).at(0), '  Informe  ');
    await tester.enterText(find.byType(TextFormField).at(1), ' Final ');
    await tester.tap(find.text('Alta'));
    await tester.pumpAndSettle();
    await _tapSave(tester);

    final task = results.single!;
    expect(task.title, 'Informe');
    expect(task.description, 'Final');
    expect(task.priority, Priority.alta);
    expect(task.completed, isFalse);
  });

  testWidgets('al editar conserva el id y el estado', (tester) async {
    final original = Task(
      id: 'abc',
      title: 'Viejo',
      dueDate: DateTime(2026, 12, 20),
      completed: true,
    );
    final results = await _openForm(tester, task: original);

    expect(find.text('Editar tarea'), findsOneWidget);
    expect(find.text('20/12/2026'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Nuevo');
    await _tapSave(tester);

    final task = results.single!;
    expect(task.id, 'abc');
    expect(task.title, 'Nuevo');
    expect(task.completed, isTrue);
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

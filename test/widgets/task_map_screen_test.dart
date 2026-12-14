import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taskflow/models/task.dart';
import 'package:taskflow/screens/task_map_screen.dart';

void main() {
  final withLocation1 = Task(
    id: 'a',
    title: 'Reunión en la plaza',
    dueDate: DateTime(2026, 12, 11),
    latitude: -16.4955,
    longitude: -68.1336,
  );
  final withLocation2 = Task(
    id: 'b',
    title: 'Recoger paquete',
    dueDate: DateTime(2026, 12, 12),
    latitude: -16.5,
    longitude: -68.12,
  );
  final withoutLocation = Task(
    id: 'c',
    title: 'Llamar al cliente',
    dueDate: DateTime(2026, 12, 13),
  );

  Future<List<Task>> pumpMap(WidgetTester tester, List<Task> tasks) async {
    final opened = <Task>[];
    await tester.pumpWidget(
      MaterialApp(
        home: TaskMapScreen(
          tasks: () => tasks,
          onOpenTask: (task) async => opened.add(task),
          loadTiles: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return opened;
  }

  testWidgets('muestra un marcador por cada tarea con ubicación', (
    tester,
  ) async {
    await pumpMap(tester, [withLocation1, withLocation2, withoutLocation]);

    final layer = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
    expect(layer.markers, hasLength(2));
    expect(find.byKey(const ValueKey('marker-a')), findsOneWidget);
    expect(find.byKey(const ValueKey('marker-c')), findsNothing);
  });

  testWidgets('la atribución de OpenStreetMap está visible', (tester) async {
    await pumpMap(tester, [withLocation1]);
    expect(
      find.textContaining('OpenStreetMap contributors', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('tocar un marcador abre el detalle de esa tarea', (tester) async {
    final opened = await pumpMap(tester, [withLocation1, withLocation2]);

    await tester.tap(find.byKey(const ValueKey('marker-b')));
    await tester.pumpAndSettle();
    expect(opened.single.id, 'b');
  });

  testWidgets('sin ubicaciones muestra un aviso', (tester) async {
    await pumpMap(tester, [withoutLocation]);
    expect(
      find.textContaining('Ninguna tarea tiene ubicación'),
      findsOneWidget,
    );
  });
}

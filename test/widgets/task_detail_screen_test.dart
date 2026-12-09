import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taskflow/models/task.dart';
import 'package:taskflow/screens/task_detail_screen.dart';
import 'package:taskflow/widgets/task_photo.dart';

import '../helpers/in_memory_favorites_repository.dart';

void main() {
  final task = Task(
    id: '7',
    title: 'Inspección',
    description: 'Llevar casco',
    dueDate: DateTime(2026, 12, 11),
    priority: Priority.alta,
    latitude: -16.5,
    longitude: -68.15,
    photoUrl: 'https://res.cloudinary.com/demo/image/upload/v1/foto.jpg',
  );

  Future<void> pumpDetail(
    WidgetTester tester,
    Task task,
    InMemoryFavoritesRepository favorites,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TaskDetailScreen(
          task: task,
          favoritesRepository: favorites,
          loadTiles: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('muestra datos, foto y ubicación de la tarea', (tester) async {
    await pumpDetail(tester, task, InMemoryFavoritesRepository());

    expect(find.text('Inspección'), findsOneWidget);
    expect(find.text('Llevar casco'), findsOneWidget);
    expect(find.text('11/12/2026'), findsOneWidget);
    expect(find.text('Prioridad alta'), findsOneWidget);
    expect(find.text('Pendiente'), findsOneWidget);
    expect(find.byType(TaskPhoto), findsOneWidget);
    expect(find.text('Ubicación'), findsOneWidget);
    expect(find.text('-16.50000, -68.15000'), findsOneWidget);
  });

  testWidgets('sin foto ni ubicación no muestra esas secciones', (
    tester,
  ) async {
    final simple = task.copyWith(clearLocation: true, clearPhoto: true);
    await pumpDetail(tester, simple, InMemoryFavoritesRepository());

    expect(find.byType(TaskPhoto), findsNothing);
    expect(find.text('Ubicación'), findsNothing);
  });

  testWidgets('la estrella del detalle guarda la favorita', (tester) async {
    final favorites = InMemoryFavoritesRepository();
    await pumpDetail(tester, task, favorites);

    await tester.tap(find.byTooltip('Marcar como favorita'));
    await tester.pumpAndSettle();
    expect(favorites.ids, {'7'});
    expect(find.byTooltip('Quitar de favoritas'), findsOneWidget);
  });
}

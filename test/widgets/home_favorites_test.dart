import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskflow/models/task.dart';
import 'package:taskflow/screens/home_screen.dart';

import '../helpers/in_memory_favorites_repository.dart';

/// Guarda tareas de ejemplo en shared_preferences simulado.
void _seedTasks(List<Task> tasks) {
  SharedPreferences.setMockInitialValues({
    'tasks': jsonEncode(tasks.map((t) => t.toJson()).toList()),
  });
}

Future<void> _pumpHome(
  WidgetTester tester,
  InMemoryFavoritesRepository favorites,
) async {
  await tester.pumpWidget(
    MaterialApp(home: HomeScreen(favoritesRepository: favorites)),
  );
  await tester.pumpAndSettle();
}

void main() {
  final compras = Task(
    id: '1',
    title: 'Comprar material',
    dueDate: DateTime(2026, 12, 10),
  );
  final informe = Task(
    id: '2',
    title: 'Entregar informe',
    dueDate: DateTime(2026, 12, 12),
  );

  testWidgets('tocar la estrella marca y desmarca la favorita', (tester) async {
    _seedTasks([compras, informe]);
    final favorites = InMemoryFavoritesRepository();
    await _pumpHome(tester, favorites);

    await tester.tap(find.byTooltip('Marcar como favorita').first);
    await tester.pumpAndSettle();
    expect(favorites.ids, {'1'});
    expect(find.byTooltip('Quitar de favoritas'), findsOneWidget);

    await tester.tap(find.byTooltip('Quitar de favoritas'));
    await tester.pumpAndSettle();
    expect(favorites.ids, isEmpty);
  });

  testWidgets('muestra como favoritas las que ya estaban guardadas', (
    tester,
  ) async {
    _seedTasks([compras, informe]);
    await _pumpHome(tester, InMemoryFavoritesRepository({'2'}));

    final tile = find.ancestor(
      of: find.text('Entregar informe'),
      matching: find.byType(ListTile),
    );
    expect(
      find.descendant(of: tile, matching: find.byIcon(Icons.star)),
      findsOneWidget,
    );
  });

  testWidgets('el botón de la barra muestra solo las favoritas', (
    tester,
  ) async {
    _seedTasks([compras, informe]);
    await _pumpHome(tester, InMemoryFavoritesRepository({'2'}));

    await tester.tap(find.byTooltip('Ver solo favoritas'));
    await tester.pumpAndSettle();
    expect(find.text('Entregar informe'), findsOneWidget);
    expect(find.text('Comprar material'), findsNothing);

    await tester.tap(find.byTooltip('Ver todas'));
    await tester.pumpAndSettle();
    expect(find.text('Comprar material'), findsOneWidget);
  });

  testWidgets('sin favoritas el filtro muestra un mensaje', (tester) async {
    _seedTasks([compras]);
    await _pumpHome(tester, InMemoryFavoritesRepository());

    await tester.tap(find.byTooltip('Ver solo favoritas'));
    await tester.pumpAndSettle();
    expect(find.text('No hay tareas favoritas'), findsOneWidget);
  });

  testWidgets('eliminar una favorita la quita y Deshacer la restaura', (
    tester,
  ) async {
    _seedTasks([compras]);
    final favorites = InMemoryFavoritesRepository({'1'});
    await _pumpHome(tester, favorites);

    await tester.tap(find.byTooltip('Eliminar'));
    await tester.pumpAndSettle();
    expect(favorites.ids, isEmpty);

    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(favorites.ids, {'1'});
    expect(find.byTooltip('Quitar de favoritas'), findsOneWidget);
  });
}

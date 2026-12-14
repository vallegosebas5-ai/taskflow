import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskflow/main.dart';

import 'helpers/in_memory_favorites_repository.dart';

// Prueba de humo: la app arranca y muestra la pantalla principal.
// (Las favoritas van en memoria para no depender de SQLite).
void main() {
  testWidgets('la app arranca en la pantalla principal', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      TaskFlowApp(favoritesRepository: InMemoryFavoritesRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.text('TaskFlow'), findsOneWidget);
  });
}

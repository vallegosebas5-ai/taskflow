import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskflow/main.dart';

// Prueba de humo: la app arranca y muestra la pantalla principal.
// (TaskFlowApp usa SQLite real para favoritas; aquí no se toca la estrella).
void main() {
  testWidgets('la app arranca en la pantalla principal', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const TaskFlowApp());
    await tester.pump();

    expect(find.text('TaskFlow'), findsOneWidget);
  });
}

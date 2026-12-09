import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:taskflow/models/task.dart';
import 'package:taskflow/screens/task_form_screen.dart';
import 'package:taskflow/services/cloudinary_service.dart';

const _photoUrl = 'https://res.cloudinary.com/demo/image/upload/v1/foto.jpg';

/// Abre el formulario desde un botón y guarda lo que devuelve al cerrar.
Future<List<Task?>> _pumpForm(WidgetTester tester, TaskFormScreen form) async {
  final results = <Task?>[];
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async {
            results.add(
              await Navigator.of(context)
                  .push<Task>(MaterialPageRoute(builder: (_) => form)),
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

/// Baja en el formulario hasta que [finder] se vea.
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  // Se cierra el aviso (SnackBar) para que no tape el botón.
  ScaffoldMessenger.of(tester.element(find.byType(TaskFormScreen)))
      .removeCurrentSnackBar();
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(finder, 200, scrollable: _formList());
  await tester.pumpAndSettle();
}

CloudinaryService _fakeCloudinary({int status = 200}) {
  return CloudinaryService(
    cloudName: 'demo',
    uploadPreset: 'sin_firma',
    client: MockClient(
      (_) async => status == 200
          ? http.Response(jsonEncode({'secure_url': _photoUrl}), 200)
          : http.Response(
              jsonEncode({
                'error': {'message': 'Invalid image file'},
              }),
              400,
            ),
    ),
  );
}

Future<XFile?> _fakePicker(ImageSource source) async => XFile.fromData(
  Uint8List.fromList([1, 2, 3]),
  name: 'foto.jpg',
  mimeType: 'image/jpeg',
);

void main() {
  testWidgets('sube la foto elegida y la guarda en la tarea', (tester) async {
    final results = await _pumpForm(
      tester,
      TaskFormScreen(cloudinary: _fakeCloudinary(), pickImage: _fakePicker),
    );

    await tester.enterText(find.byType(TextFormField).first, 'Con foto');
    await _scrollTo(tester, find.text('Galería'));
    await tester.tap(find.text('Galería'));
    await tester.pumpAndSettle();
    expect(find.text('Foto subida'), findsOneWidget);

    await _scrollTo(tester, find.text('Guardar'));
    // Guardar es lo último del formulario: se baja hasta el final.
    await tester.drag(_formList(), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(results.single!.title, 'Con foto');
    expect(results.single!.photoUrl, _photoUrl);
  });

  testWidgets('si Cloudinary falla muestra el error y no guarda la foto', (
    tester,
  ) async {
    final results = await _pumpForm(
      tester,
      TaskFormScreen(
        cloudinary: _fakeCloudinary(status: 400),
        pickImage: _fakePicker,
      ),
    );

    await tester.enterText(find.byType(TextFormField).first, 'Sin foto');
    await _scrollTo(tester, find.text('Cámara'));
    await tester.tap(find.text('Cámara'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Invalid image file'), findsOneWidget);

    await _scrollTo(tester, find.text('Guardar'));
    // Guardar es lo último del formulario: se baja hasta el final.
    await tester.drag(_formList(), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(results.single!.photoUrl, isNull);
  });

  testWidgets('sin configuración los botones de foto están desactivados', (
    tester,
  ) async {
    await _pumpForm(
      tester,
      TaskFormScreen(
        cloudinary: CloudinaryService(cloudName: '', uploadPreset: ''),
      ),
    );

    final gallery = find.ancestor(
      of: find.text('Galería'),
      matching: find.bySubtype<ButtonStyleButton>(),
    );
    expect(tester.widget<ButtonStyleButton>(gallery).enabled, isFalse);
    expect(find.textContaining('configurar Cloudinary'), findsOneWidget);
  });

  testWidgets('al editar conserva la ubicación y se puede quitar', (
    tester,
  ) async {
    final task = Task(
      id: '1',
      title: 'Con lugar',
      dueDate: DateTime(2026, 12, 11),
      latitude: -16.5,
      longitude: -68.15,
    );
    final results = await _pumpForm(
      tester,
      TaskFormScreen(
        task: task,
        cloudinary: CloudinaryService(cloudName: '', uploadPreset: ''),
      ),
    );
    expect(find.text('-16.50000, -68.15000'), findsOneWidget);

    await _scrollTo(tester, find.byTooltip('Quitar ubicación'));
    await tester.tap(find.byTooltip('Quitar ubicación'));
    await tester.pumpAndSettle();
    expect(find.text('Agregar ubicación'), findsOneWidget);

    await _scrollTo(tester, find.text('Guardar'));
    // Guardar es lo último del formulario: se baja hasta el final.
    await tester.drag(_formList(), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(results.single!.hasLocation, isFalse);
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

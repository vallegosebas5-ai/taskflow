import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/models/task.dart';

void main() {
  final base = Task(
    id: '1',
    title: 'Visitar obra',
    description: 'Revisar avance',
    dueDate: DateTime(2026, 12, 11),
    priority: Priority.alta,
  );

  test('toJson y fromJson conservan ubicación y foto', () {
    final task = base.copyWith(
      latitude: -16.5,
      longitude: -68.15,
      photoUrl: 'https://res.cloudinary.com/demo/image/upload/v1/a.jpg',
    );
    final copy = Task.fromJson(task.toJson());

    expect(copy.title, 'Visitar obra');
    expect(copy.priority, Priority.alta);
    expect(copy.latitude, -16.5);
    expect(copy.longitude, -68.15);
    expect(copy.photoUrl, task.photoUrl);
    expect(copy.hasLocation, isTrue);
    expect(copy.hasPhoto, isTrue);
  });

  test('lee tareas guardadas antes, sin ubicación ni foto', () {
    final task = Task.fromJson({
      'id': '9',
      'title': 'Tarea antigua',
      'dueDate': '2026-12-01T00:00:00.000',
      'priority': 'baja',
      'completed': true,
    });
    expect(task.hasLocation, isFalse);
    expect(task.hasPhoto, isFalse);
    expect(task.completed, isTrue);
    expect(task.toJson().containsKey('latitude'), isFalse);
  });

  test('acepta coordenadas enteras en el JSON', () {
    final json = base.toJson()
      ..['latitude'] = -16
      ..['longitude'] = -68;
    final task = Task.fromJson(json);
    expect(task.latitude, -16.0);
    expect(task.longitude, -68.0);
  });

  test('copyWith mantiene los datos y permite quitar ubicación y foto', () {
    final task = base.copyWith(
      latitude: 1,
      longitude: 2,
      photoUrl: 'https://x/y.jpg',
    );
    expect(task.copyWith(title: 'Otro').hasLocation, isTrue);

    final cleared = task.copyWith(clearLocation: true, clearPhoto: true);
    expect(cleared.hasLocation, isFalse);
    expect(cleared.hasPhoto, isFalse);
    expect(cleared.title, 'Visitar obra');
  });
}

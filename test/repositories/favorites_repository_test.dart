import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:taskflow/repositories/favorites_repository.dart';

void main() {
  // En las pruebas se usa SQLite de escritorio (FFI) en lugar del de Android.
  setUpAll(sqfliteFfiInit);

  group('SqliteFavoritesRepository', () {
    late SqliteFavoritesRepository repo;

    setUp(() {
      repo = SqliteFavoritesRepository(
        factory: databaseFactoryFfi,
        databasePath: inMemoryDatabasePath,
      );
    });

    tearDown(() => repo.close());

    test('empieza sin favoritas', () async {
      expect(await repo.getFavoriteIds(), isEmpty);
      expect(await repo.isFavorite('1'), isFalse);
    });

    test('agrega y quita favoritas', () async {
      await repo.addFavorite('1');
      await repo.addFavorite('2');
      expect(await repo.getFavoriteIds(), {'1', '2'});

      await repo.removeFavorite('1');
      expect(await repo.getFavoriteIds(), {'2'});
    });

    test('agregar dos veces la misma no la duplica ni falla', () async {
      await repo.addFavorite('1');
      await repo.addFavorite('1');
      expect(await repo.getFavoriteIds(), {'1'});
    });

    test('toggleFavorite alterna y devuelve el estado nuevo', () async {
      expect(await repo.toggleFavorite('1'), isTrue);
      expect(await repo.isFavorite('1'), isTrue);
      expect(await repo.toggleFavorite('1'), isFalse);
      expect(await repo.isFavorite('1'), isFalse);
    });
  });

  test('las favoritas siguen guardadas al cerrar y volver a abrir', () async {
    final dir = await Directory.systemTemp.createTemp('taskflow_test_');
    final path = p.join(dir.path, 'taskflow.db');
    try {
      final first = SqliteFavoritesRepository(
        factory: databaseFactoryFfi,
        databasePath: path,
      );
      await first.addFavorite('tarea-1');
      await first.close();

      // Simula volver a abrir la app con una conexión nueva.
      final second = SqliteFavoritesRepository(
        factory: databaseFactoryFfi,
        databasePath: path,
      );
      expect(await second.isFavorite('tarea-1'), isTrue);

      // Y los datos están en la tabla favorites.
      final db = await databaseFactoryFfi.openDatabase(path);
      final rows = await db.query(SqliteFavoritesRepository.table);
      expect(rows.single['task_id'], 'tarea-1');
      expect(rows.single['created_at'], isNotNull);
      await db.close();
      await second.close();
    } finally {
      await dir.delete(recursive: true);
    }
  });
}

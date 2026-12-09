import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Guarda qué tareas marcó el usuario como favoritas.
///
/// Se define como interfaz para que las pantallas no dependan de SQLite
/// y en las pruebas se pueda usar una versión en memoria.
abstract class FavoritesRepository {
  /// Devuelve los id de todas las tareas favoritas.
  Future<Set<String>> getFavoriteIds();

  Future<bool> isFavorite(String taskId);

  Future<void> addFavorite(String taskId);

  Future<void> removeFavorite(String taskId);

  /// Cambia el estado de favorita y devuelve el estado nuevo.
  Future<bool> toggleFavorite(String taskId) async {
    if (await isFavorite(taskId)) {
      await removeFavorite(taskId);
      return false;
    }
    await addFavorite(taskId);
    return true;
  }
}

/// Implementación con SQLite (paquete sqflite).
///
/// Los favoritos viven en la tabla `favorites` de la base local
/// `taskflow.db`, así que se conservan al cerrar y abrir la app.
class SqliteFavoritesRepository extends FavoritesRepository {
  static const databaseName = 'taskflow.db';
  static const table = 'favorites';
  static const _version = 1;

  /// null = la base de sqflite del teléfono (se busca al abrir).
  final DatabaseFactory? factory;

  /// Ruta de la base. Si es null se usa la carpeta de bases de la app.
  final String? databasePath;
  Future<Database>? _database;

  /// [factory] y [databasePath] solo se cambian en las pruebas
  /// (por ejemplo, para usar una base en memoria).
  SqliteFavoritesRepository({this.factory, this.databasePath});

  /// Abre la base una sola vez y reutiliza la conexión.
  Future<Database> get _db => _database ??= _open();

  Future<Database> _open() async {
    // Si SQLite no está disponible, el error salta aquí (al usarlo) y la
    // pantalla lo maneja, en vez de fallar al crear el repositorio.
    final factory = this.factory ?? databaseFactory;
    final path =
        databasePath ?? p.join(await factory.getDatabasesPath(), databaseName);
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _version,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE $table (
              task_id TEXT PRIMARY KEY,
              created_at TEXT NOT NULL
            )
          ''');
        },
      ),
    );
  }

  @override
  Future<Set<String>> getFavoriteIds() async {
    final rows = await (await _db).query(table, columns: ['task_id']);
    return rows.map((row) => row['task_id'] as String).toSet();
  }

  @override
  Future<bool> isFavorite(String taskId) async {
    final rows = await (await _db).query(
      table,
      columns: ['task_id'],
      where: 'task_id = ?',
      whereArgs: [taskId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  @override
  Future<void> addFavorite(String taskId) async {
    await (await _db).insert(
      table,
      {'task_id': taskId, 'created_at': DateTime.now().toIso8601String()},
      // Si ya era favorita no se duplica ni falla.
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  @override
  Future<void> removeFavorite(String taskId) async {
    await (await _db).delete(table, where: 'task_id = ?', whereArgs: [taskId]);
  }

  /// Cierra la conexión (se usa sobre todo en las pruebas).
  Future<void> close() async {
    final db = _database;
    _database = null;
    if (db != null) await (await db).close();
  }
}

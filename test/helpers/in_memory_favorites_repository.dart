import 'package:taskflow/repositories/favorites_repository.dart';

/// Repositorio de favoritas en memoria para las pruebas de pantallas.
class InMemoryFavoritesRepository extends FavoritesRepository {
  final Set<String> ids;

  InMemoryFavoritesRepository([Set<String>? initial]) : ids = {...?initial};

  @override
  Future<Set<String>> getFavoriteIds() async => {...ids};

  @override
  Future<bool> isFavorite(String taskId) async => ids.contains(taskId);

  @override
  Future<void> addFavorite(String taskId) async => ids.add(taskId);

  @override
  Future<void> removeFavorite(String taskId) async => ids.remove(taskId);
}

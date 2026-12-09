import 'package:material_ui/material_ui.dart';

/// Nivel de prioridad de una tarea.
enum Priority { alta, media, baja }

extension PriorityDetails on Priority {
  String get label {
    switch (this) {
      case Priority.alta:
        return 'Alta';
      case Priority.media:
        return 'Media';
      case Priority.baja:
        return 'Baja';
    }
  }

  Color get color {
    switch (this) {
      case Priority.alta:
        return Colors.red;
      case Priority.media:
        return Colors.orange;
      case Priority.baja:
        return Colors.green;
    }
  }
}

/// Modelo de una tarea de TaskFlow.
class Task {
  final String id;
  final String title;
  final String description;
  final DateTime dueDate;
  final Priority priority;
  final bool completed;

  /// Ubicación de la tarea (opcional). Se muestra como marcador en el mapa.
  final double? latitude;
  final double? longitude;

  /// URL pública (https) de la foto subida a Cloudinary (opcional).
  final String? photoUrl;

  const Task({
    required this.id,
    required this.title,
    this.description = '',
    required this.dueDate,
    this.priority = Priority.media,
    this.completed = false,
    this.latitude,
    this.longitude,
    this.photoUrl,
  });

  /// true si la tarea tiene latitud y longitud.
  bool get hasLocation => latitude != null && longitude != null;

  /// true si la tarea tiene una foto subida.
  bool get hasPhoto => photoUrl != null && photoUrl!.isNotEmpty;

  /// Copia la tarea cambiando solo los campos indicados.
  ///
  /// Como `null` significa "no cambiar", para borrar la ubicación o la foto
  /// se usan [clearLocation] y [clearPhoto].
  Task copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? dueDate,
    Priority? priority,
    bool? completed,
    double? latitude,
    double? longitude,
    String? photoUrl,
    bool clearLocation = false,
    bool clearPhoto = false,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      priority: priority ?? this.priority,
      completed: completed ?? this.completed,
      latitude: clearLocation ? null : (latitude ?? this.latitude),
      longitude: clearLocation ? null : (longitude ?? this.longitude),
      photoUrl: clearPhoto ? null : (photoUrl ?? this.photoUrl),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'dueDate': dueDate.toIso8601String(),
        'priority': priority.name,
        'completed': completed,
        if (hasLocation) 'latitude': latitude,
        if (hasLocation) 'longitude': longitude,
        if (hasPhoto) 'photoUrl': photoUrl,
      };

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'] as String,
      title: json['title'] as String,
      description: (json['description'] as String?) ?? '',
      dueDate: DateTime.parse(json['dueDate'] as String),
      priority: Priority.values.firstWhere(
        (p) => p.name == json['priority'],
        orElse: () => Priority.media,
      ),
      completed: (json['completed'] as bool?) ?? false,
      // Las tareas guardadas antes no tienen estos campos: quedan en null.
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      photoUrl: json['photoUrl'] as String?,
    );
  }
}

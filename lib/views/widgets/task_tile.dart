import 'package:material_ui/material_ui.dart';

import '../../models/task.dart';

/// Elemento de la lista que muestra una tarea.
class TaskTile extends StatelessWidget {
  final Task task;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;
  final VoidCallback? onTap;

  /// Si la tarea está marcada como favorita (estrella llena).
  final bool isFavorite;

  /// Al tocar la estrella. Si es null, la estrella no se muestra.
  final VoidCallback? onToggleFavorite;

  const TaskTile({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onDelete,
    this.onTap,
    this.isFavorite = false,
    this.onToggleFavorite,
  });

  String _formatDate(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day/$month/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final color = task.priority.color;
    final textStyle = task.completed
        ? const TextStyle(
            decoration: TextDecoration.lineThrough,
            color: Colors.grey,
          )
        : null;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color, width: 2),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Checkbox(
          value: task.completed,
          activeColor: color,
          onChanged: (value) => onToggle(value ?? false),
        ),
        title: Text(task.title, style: textStyle),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (task.description.isNotEmpty)
              Text(
                task.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textStyle,
              ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.calendar_today, size: 14),
                const SizedBox(width: 4),
                Text(_formatDate(task.dueDate)),
                const SizedBox(width: 12),
                Icon(Icons.flag, size: 14, color: color),
                const SizedBox(width: 4),
                Text(task.priority.label, style: TextStyle(color: color)),
              ],
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onToggleFavorite != null)
              IconButton(
                icon: Icon(
                  isFavorite ? Icons.star : Icons.star_border,
                  color: isFavorite ? Colors.amber : null,
                ),
                tooltip:
                    isFavorite ? 'Quitar de favoritas' : 'Marcar como favorita',
                onPressed: onToggleFavorite,
              ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Eliminar',
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}

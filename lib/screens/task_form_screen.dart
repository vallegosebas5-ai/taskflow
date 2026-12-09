import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../models/task.dart';
import '../services/cloudinary_service.dart';
import '../widgets/task_photo.dart';
import 'location_picker_screen.dart';

/// Formulario para crear o editar una tarea.
/// Devuelve la [Task] resultante con `Navigator.pop`.
class TaskFormScreen extends StatefulWidget {
  final Task? task;

  /// Servicio para subir la foto. Si no se pasa, usa la configuración
  /// de compilación (ver README). Las pruebas pasan uno simulado.
  final CloudinaryService? cloudinary;

  /// Elige una imagen de la galería o la cámara. Las pruebas lo reemplazan.
  final Future<XFile?> Function(ImageSource source)? pickImage;

  const TaskFormScreen({
    super.key,
    this.task,
    this.cloudinary,
    this.pickImage,
  });

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late DateTime _dueDate;
  late Priority _priority;
  late final CloudinaryService _cloudinary;
  LatLng? _location;
  String? _photoUrl;
  bool _uploading = false;

  bool get _isEditing => widget.task != null;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _titleController = TextEditingController(text: task?.title ?? '');
    _descriptionController =
        TextEditingController(text: task?.description ?? '');
    _dueDate = task?.dueDate ?? DateTime.now();
    _priority = task?.priority ?? Priority.media;
    _cloudinary = widget.cloudinary ?? CloudinaryService();
    if (task != null && task.hasLocation) {
      _location = LatLng(task.latitude!, task.longitude!);
    }
    _photoUrl = task?.photoUrl;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime d) {
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day/$month/${d.year}';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _pickLocation() async {
    final picked = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => LocationPickerScreen(initialLocation: _location),
      ),
    );
    if (picked != null) setState(() => _location = picked);
  }

  Future<XFile?> _pick(ImageSource source) {
    final custom = widget.pickImage;
    if (custom != null) return custom(source);
    // Se reduce la foto antes de subirla para gastar menos datos.
    return ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
  }

  Future<void> _pickAndUploadPhoto(ImageSource source) async {
    final XFile? file;
    try {
      file = await _pick(source);
    } catch (_) {
      _showMessage(
        source == ImageSource.camera
            ? 'No se pudo abrir la cámara'
            : 'No se pudo abrir la galería',
      );
      return;
    }
    if (file == null) return; // El usuario canceló.

    setState(() => _uploading = true);
    try {
      final bytes = await file.readAsBytes();
      final url = await _cloudinary.uploadImage(bytes, fileName: file.name);
      if (!mounted) return;
      setState(() => _photoUrl = url);
      _showMessage('Foto subida');
    } on CloudinaryException catch (e) {
      _showMessage(e.message);
    } catch (_) {
      _showMessage('No se pudo leer la foto elegida');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  void _save() {
    if (_uploading) return;
    if (!_formKey.currentState!.validate()) return;

    final task = Task(
      id: widget.task?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      dueDate: _dueDate,
      priority: _priority,
      completed: widget.task?.completed ?? false,
      latitude: _location?.latitude,
      longitude: _location?.longitude,
      photoUrl: _photoUrl,
    );
    Navigator.of(context).pop(task);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar tarea' : 'Nueva tarea'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Título',
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'El título es obligatorio'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Descripción',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(4),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Fecha límite',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today),
                ),
                child: Text(_formatDate(_dueDate)),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Prioridad'),
            const SizedBox(height: 8),
            SegmentedButton<Priority>(
              segments: Priority.values
                  .map(
                    (p) => ButtonSegment<Priority>(
                      value: p,
                      label: Text(p.label),
                      icon: Icon(Icons.flag, color: p.color),
                    ),
                  )
                  .toList(),
              selected: {_priority},
              onSelectionChanged: (selection) =>
                  setState(() => _priority = selection.first),
            ),
            const SizedBox(height: 24),
            _buildLocationSection(),
            const SizedBox(height: 24),
            _buildPhotoSection(),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _uploading ? null : _save,
              icon: const Icon(Icons.save),
              label: Text(_uploading ? 'Subiendo foto...' : 'Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationSection() {
    final location = _location;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Ubicación (opcional)'),
        const SizedBox(height: 8),
        if (location == null)
          OutlinedButton.icon(
            onPressed: _pickLocation,
            icon: const Icon(Icons.add_location_alt_outlined),
            label: const Text('Agregar ubicación'),
          )
        else
          Row(
            children: [
              const Icon(Icons.location_on),
              const SizedBox(width: 8),
              Expanded(child: Text(formatLatLng(location))),
              TextButton(
                onPressed: _pickLocation,
                child: const Text('Cambiar'),
              ),
              IconButton(
                tooltip: 'Quitar ubicación',
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => _location = null),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildPhotoSection() {
    final photoUrl = _photoUrl;
    final canUpload = _cloudinary.isConfigured && !_uploading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Foto (opcional)'),
        const SizedBox(height: 8),
        if (photoUrl != null) ...[
          TaskPhoto(url: photoUrl, height: 180),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _uploading
                  ? null
                  : () => setState(() => _photoUrl = null),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Quitar foto'),
            ),
          ),
        ],
        if (_uploading) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: 4),
          const Text('Subiendo foto a Cloudinary...'),
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: canUpload
                    ? () => _pickAndUploadPhoto(ImageSource.gallery)
                    : null,
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Galería'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: canUpload
                    ? () => _pickAndUploadPhoto(ImageSource.camera)
                    : null,
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Cámara'),
              ),
            ),
          ],
        ),
        if (!_cloudinary.isConfigured)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Para subir fotos hay que configurar Cloudinary (ver README).',
            ),
          ),
      ],
    );
  }
}

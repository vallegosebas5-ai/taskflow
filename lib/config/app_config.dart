/// Configuración que se pasa al compilar, para no guardar datos de cuentas
/// en el repositorio.
///
/// Se cargan con:
/// `flutter run --dart-define-from-file=cloudinary.json`
/// (`cloudinary.json` viene en el repositorio; ver el README).
class AppConfig {
  AppConfig._();

  /// Nombre de la cuenta (cloud name) de Cloudinary.
  static const cloudinaryCloudName = String.fromEnvironment(
    'CLOUDINARY_CLOUD_NAME',
  );

  /// Upload preset de Cloudinary en modo "Unsigned" (sin firma).
  /// Con un preset sin firma la app no necesita el API secret.
  static const cloudinaryUploadPreset = String.fromEnvironment(
    'CLOUDINARY_UPLOAD_PRESET',
  );

  /// Carpeta de la Media Library donde se guardan las fotos.
  static const cloudinaryFolder = String.fromEnvironment(
    'CLOUDINARY_FOLDER',
    defaultValue: 'taskflow',
  );

  /// Identificador de la app que se manda a los servidores de OpenStreetMap,
  /// como pide su política de uso de teselas.
  static const osmUserAgentPackageName = 'com.example.taskflow';
}

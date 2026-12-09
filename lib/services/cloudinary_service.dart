import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';

/// Error al subir una foto, con un mensaje listo para mostrar al usuario.
class CloudinaryException implements Exception {
  final String message;

  const CloudinaryException(this.message);

  @override
  String toString() => message;
}

/// Sube fotos a Cloudinary con un upload preset sin firma (unsigned).
///
/// No usa el API key ni el API secret: solo el cloud name y el nombre del
/// preset, que no son secretos y se pasan al compilar (ver [AppConfig]).
class CloudinaryService {
  final String cloudName;
  final String uploadPreset;
  final String folder;
  final http.Client _client;

  CloudinaryService({
    String? cloudName,
    String? uploadPreset,
    String? folder,
    http.Client? client,
  }) : cloudName = cloudName ?? AppConfig.cloudinaryCloudName,
       uploadPreset = uploadPreset ?? AppConfig.cloudinaryUploadPreset,
       folder = folder ?? AppConfig.cloudinaryFolder,
       _client = client ?? http.Client();

  /// true si están el cloud name y el preset.
  bool get isConfigured => cloudName.isNotEmpty && uploadPreset.isNotEmpty;

  Uri get _uploadUri =>
      Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');

  /// Sube la imagen y devuelve su URL pública (`secure_url`).
  ///
  /// Lanza [CloudinaryException] si falta configuración, no hay conexión
  /// o Cloudinary rechaza la imagen.
  Future<String> uploadImage(
    Uint8List bytes, {
    required String fileName,
  }) async {
    if (!isConfigured) {
      throw const CloudinaryException(
        'Cloudinary no está configurado. Revisa el README.',
      );
    }

    final request = http.MultipartRequest('POST', _uploadUri)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: fileName),
      );
    if (folder.isNotEmpty) request.fields['folder'] = folder;

    final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(const Duration(seconds: 60)),
      );
    } catch (_) {
      throw const CloudinaryException(
        'No se pudo subir la foto. Revisa tu conexión a internet.',
      );
    }

    Map<String, dynamic> body;
    try {
      body = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      body = {};
    }

    if (response.statusCode != 200) {
      final detail = (body['error'] as Map<String, dynamic>?)?['message'];
      throw CloudinaryException(
        detail == null
            ? 'Cloudinary rechazó la foto (código ${response.statusCode}).'
            : 'Cloudinary rechazó la foto: $detail',
      );
    }

    final url = body['secure_url'] as String?;
    if (url == null) {
      throw const CloudinaryException(
        'Cloudinary no devolvió la URL de la foto.',
      );
    }
    return url;
  }

  /// Devuelve una versión más liviana de una foto de Cloudinary
  /// (ancho máximo, calidad y formato automáticos).
  /// Si la URL no es de Cloudinary, la devuelve igual.
  static String optimizedUrl(String url, {int width = 800}) {
    const marker = '/image/upload/';
    if (!url.contains('res.cloudinary.com') || !url.contains(marker)) {
      return url;
    }
    return url.replaceFirst(marker, '${marker}c_limit,w_$width,q_auto,f_auto/');
  }
}

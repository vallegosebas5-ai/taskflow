import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:taskflow/services/cloudinary_service.dart';

void main() {
  final bytes = Uint8List.fromList([1, 2, 3]);

  CloudinaryService service(MockClient client) => CloudinaryService(
    cloudName: 'demo',
    uploadPreset: 'sin_firma',
    folder: 'taskflow',
    client: client,
  );

  test('sube con el preset sin firma y devuelve secure_url', () async {
    late http.BaseRequest sent;
    late String body;
    final client = MockClient.streaming((request, stream) async {
      sent = request;
      body = utf8.decode(await stream.toBytes(), allowMalformed: true);
      return http.StreamedResponse(
        Stream.value(
          utf8.encode(
            jsonEncode({
              'secure_url': 'https://res.cloudinary.com/demo/image/upload/v1/taskflow/f.jpg',
            }),
          ),
        ),
        200,
      );
    });

    final url = await service(client).uploadImage(bytes, fileName: 'f.jpg');

    expect(
      url,
      'https://res.cloudinary.com/demo/image/upload/v1/taskflow/f.jpg',
    );
    expect(sent.method, 'POST');
    expect(
      sent.url.toString(),
      'https://api.cloudinary.com/v1_1/demo/image/upload',
    );
    expect(body, contains('name="upload_preset"'));
    expect(body, contains('sin_firma'));
    expect(body, contains('name="folder"'));
    // Sin firma: no se manda api_key ni signature.
    expect(body, isNot(contains('api_key')));
    expect(body, isNot(contains('signature')));
  });

  test('muestra el mensaje de error de Cloudinary', () async {
    final client = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'error': {'message': 'Upload preset not found'},
        }),
        400,
      ),
    );

    expect(
      () => service(client).uploadImage(bytes, fileName: 'f.jpg'),
      throwsA(
        isA<CloudinaryException>().having(
          (e) => e.message,
          'message',
          contains('Upload preset not found'),
        ),
      ),
    );
  });

  test('sin conexión lanza un mensaje claro', () async {
    final client = MockClient((_) async => throw Exception('sin red'));
    expect(
      () => service(client).uploadImage(bytes, fileName: 'f.jpg'),
      throwsA(
        isA<CloudinaryException>().having(
          (e) => e.message,
          'message',
          contains('conexión'),
        ),
      ),
    );
  });

  test('sin configuración no intenta subir', () async {
    var called = false;
    final client = MockClient((_) async {
      called = true;
      return http.Response('{}', 200);
    });
    final empty = CloudinaryService(
      cloudName: '',
      uploadPreset: '',
      client: client,
    );

    expect(empty.isConfigured, isFalse);
    await expectLater(
      empty.uploadImage(bytes, fileName: 'f.jpg'),
      throwsA(isA<CloudinaryException>()),
    );
    expect(called, isFalse);
  });

  test('optimizedUrl agrega la transformación solo a URLs de Cloudinary', () {
    expect(
      CloudinaryService.optimizedUrl(
        'https://res.cloudinary.com/demo/image/upload/v1/a.jpg',
        width: 400,
      ),
      'https://res.cloudinary.com/demo/image/upload/c_limit,w_400,q_auto,f_auto/v1/a.jpg',
    );
    expect(
      CloudinaryService.optimizedUrl('https://otro.com/a.jpg'),
      'https://otro.com/a.jpg',
    );
  });
}

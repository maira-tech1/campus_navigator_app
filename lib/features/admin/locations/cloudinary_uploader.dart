import 'dart:async';
import 'dart:convert';

import 'package:campusnav/core/core.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

/// Thrown when a photo could not be uploaded to Cloudinary.
class CloudinaryUploadException implements Exception {
  const CloudinaryUploadException(this.message);
  final String message;

  @override
  String toString() => 'CloudinaryUploadException: $message';
}

/// Unsigned upload to Cloudinary (contract section 5). Never holds the API secret.
class CloudinaryUploader {
  const CloudinaryUploader();

  static const _timeout = Duration(seconds: 30);

  /// Uploads [file] and returns its `secure_url`.
  Future<String> upload(XFile file) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/${AppConfig.cloudinaryCloudName}/image/upload',
    );
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = AppConfig.cloudinaryUploadPreset
      ..fields['folder'] = 'campus-navigator'
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          await file.readAsBytes(),
          filename: file.name,
        ),
      );

    try {
      final streamed = await request.send().timeout(_timeout);
      final response = await http.Response.fromStream(streamed)
          .timeout(_timeout);
      if (response.statusCode != 200) {
        throw CloudinaryUploadException('HTTP ${response.statusCode}');
      }
      final body = jsonDecode(response.body);
      final url = body is Map ? body['secure_url'] : null;
      if (url is! String || url.isEmpty) {
        throw const CloudinaryUploadException('Missing secure_url');
      }
      return url;
    } on CloudinaryUploadException {
      rethrow;
    } on TimeoutException {
      throw const CloudinaryUploadException('Timed out');
    } catch (e) {
      throw CloudinaryUploadException('$e');
    }
  }
}

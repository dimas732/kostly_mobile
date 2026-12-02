import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CloudinaryService {
  static const String _cloudName = 'phvmr5g6';
  static const String _uploadPreset = 'kostly_unsigned';

  Future<String> uploadImage(XFile file, {String folder = 'kost_ly'}) async {
    if (_cloudName.trim().isEmpty || _uploadPreset.trim().isEmpty) {
      throw Exception(
        'Cloud Name atau Upload Preset Cloudinary belum diatur.',
      );
    }

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset
      ..fields['folder'] = folder;

    final bytes = await file.readAsBytes();
    final filename = file.name.isNotEmpty ? file.name : 'kos_image.jpg';

    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        bytes,
        filename: filename,
      ),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Upload ke Cloudinary gagal (${response.statusCode}): ${response.body}',
      );
    }

    final Map<String, dynamic> data =
    jsonDecode(response.body) as Map<String, dynamic>;
    final String? secureUrl = data['secure_url'] as String?;

    if (secureUrl == null || secureUrl.isEmpty) {
      throw Exception('Respons Cloudinary tidak menyertakan secure_url.');
    }

    return secureUrl;
  }

  Future<List<String>> uploadMultipleImages(
      List<XFile> files, {
        String folder = 'kost_ly',
      }) async {
    final List<String> urls = [];
    for (final file in files) {
      final url = await uploadImage(file, folder: folder);
      urls.add(url);
    }
    return urls;
  }
}
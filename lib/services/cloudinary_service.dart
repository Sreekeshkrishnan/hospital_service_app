import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/foundation.dart';

class CloudinaryService {
  static const String cloudName = 'da10c1skl';
  static const String uploadPreset = 'hospital_app';

  /// Uploads an image file to Cloudinary and returns the download URL
  static Future<String?> uploadImage(File imageFile, String folder) async {
    try {
      final uri = Uri.parse(
        'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
      );

      final request = http.MultipartRequest('POST', uri);

      request.fields['upload_preset'] = uploadPreset;
      request.fields['folder'] = folder;

      request.files.add(
        await http.MultipartFile.fromPath('file', imageFile.path),
      );

      final response = await request.send();
      final responseData = await response.stream.toBytes();
      final responseString = String.fromCharCodes(responseData);
      final jsonData = jsonDecode(responseString);

      if (response.statusCode == 200) {
        final url = jsonData['secure_url'] as String?;
        debugPrint('Cloudinary upload success: $url');
        return url;
      } else {
        debugPrint('Cloudinary upload failed: $responseString');
        return null;
      }
    } catch (e) {
      debugPrint('CloudinaryService error: $e');
      return null;
    }
  }
}
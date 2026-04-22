import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Unsigned upload preset on Cloudinary dashboard (Mode = Unsigned).
const String kCloudinaryCloudName = 'dzmaxy3gw';

/// Matches Cloudinary dashboard → Upload → Upload presets → `unsigned_upload`.
const String kCloudinaryUploadPreset = 'unsigned_upload';

final Uri kCloudinaryUploadUri = Uri.parse(
  'https://api.cloudinary.com/v1_1/$kCloudinaryCloudName/image/upload',
);

/// Uploads a local image file via unsigned preset; returns `secure_url` or null.
Future<String?> uploadImageFileToCloudinary(File file) async {
  final request = http.MultipartRequest('POST', kCloudinaryUploadUri);
  request.fields['upload_preset'] = kCloudinaryUploadPreset;
  request.files.add(await http.MultipartFile.fromPath('file', file.path));

  final streamed = await request.send();
  final res = await http.Response.fromStream(streamed);

  if (res.statusCode == 200) {
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return data['secure_url'] as String?;
  }

  debugPrint(
    'Cloudinary upload failed: ${res.statusCode} ${res.body}',
  );
  return null;
}

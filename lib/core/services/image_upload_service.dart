import 'dart:convert';
import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const _cloudName = 'rugayi';
const _uploadPreset = 'Unsigned Preset';

class ImageUploadService {
  final _picker = ImagePicker();

  /// Opens the system image picker, compresses the selected image, uploads it
  /// to Cloudinary via an unsigned upload preset, and returns the secure URL.
  ///
  /// [folder] is the Cloudinary folder path (e.g. `users/uid` or `startups/id`).
  /// Returns `null` if the user cancels the picker.
  Future<String?> pickAndUpload({
    required String folder,
    int maxDimension = 512,
    int quality = 85,
  }) async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: maxDimension.toDouble(),
      maxHeight: maxDimension.toDouble(),
      imageQuality: quality,
    );
    if (picked == null) return null;

    final compressed = await _compress(File(picked.path), quality);
    return _upload(compressed, folder);
  }

  Future<String> _upload(File file, String folder) async {
    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
    );
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset
      ..fields['folder'] = folder
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    final streamed = await request.send();
    final body = await streamed.stream.bytesToString();

    if (streamed.statusCode != 200) {
      throw Exception('Cloudinary upload failed (${streamed.statusCode}): $body');
    }

    final json = jsonDecode(body) as Map<String, dynamic>;
    return json['secure_url'] as String;
  }

  Future<File> _compress(File file, int quality) async {
    final dir = await getTemporaryDirectory();
    final outPath = p.join(
      dir.path,
      '${p.basenameWithoutExtension(file.path)}_c.jpg',
    );
    final result = await FlutterImageCompress.compressAndGetFile(
      file.absolute.path,
      outPath,
      quality: quality,
      format: CompressFormat.jpeg,
    );
    return result != null ? File(result.path) : file;
  }
}

final imageUploadServiceProvider = Provider<ImageUploadService>((ref) {
  return ImageUploadService();
});

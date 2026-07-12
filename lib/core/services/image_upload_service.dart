import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../firebase_providers.dart';

class ImageUploadService {
  ImageUploadService(this._storage);
  final FirebaseStorage _storage;

  final _picker = ImagePicker();

  /// Opens the system image picker, compresses the selected image, uploads it
  /// to [storagePath], and returns the public download URL.
  ///
  /// Returns `null` if the user cancels the picker.
  Future<String?> pickAndUpload({
    required String storagePath,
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
    final ref = _storage.ref().child(storagePath);
    await ref.putFile(
      compressed,
      SettableMetadata(contentType: 'image/jpeg'),
    );
    return await ref.getDownloadURL();
  }

  Future<File> _compress(File file, int quality) async {
    final dir = await getTemporaryDirectory();
    final outPath = p.join(dir.path, '${p.basenameWithoutExtension(file.path)}_c.jpg');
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
  return ImageUploadService(ref.watch(firebaseStorageProvider));
});

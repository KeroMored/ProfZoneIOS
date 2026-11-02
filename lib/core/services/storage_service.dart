import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';

import '../utils/logger.dart';

class StorageService {
  final FirebaseStorage _storage;

  StorageService({required FirebaseStorage storage}) : _storage = storage;

  Future<String?> uploadFile({
    required File file,
    required String path,
    String? contentType,
    Function(double)? onProgress,
  }) async {
    try {
      final ref = _storage.ref().child(path);
      final uploadTask = ref.putFile(
        file,
        SettableMetadata(contentType: contentType),
      );

      uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
        final progress = snapshot.bytesTransferred / snapshot.totalBytes;
        onProgress?.call(progress);
      });

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();
      
      AppLogger.info('File uploaded successfully: $path');
      return downloadUrl;
    } catch (e) {
      AppLogger.error('Failed to upload file', e);
      return null;
    }
  }

  Future<bool> deleteFile(String path) async {
    try {
      await _storage.ref().child(path).delete();
      AppLogger.info('File deleted successfully: $path');
      return true;
    } catch (e) {
      AppLogger.error('Failed to delete file', e);
      return false;
    }
  }

  Future<String?> getDownloadUrl(String path) async {
    try {
      final downloadUrl = await _storage.ref().child(path).getDownloadURL();
      return downloadUrl;
    } catch (e) {
      AppLogger.error('Failed to get download URL', e);
      return null;
    }
  }
}

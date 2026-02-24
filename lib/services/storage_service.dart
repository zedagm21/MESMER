import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path/path.dart' as path;

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Upload a file and return the download URL
  Future<String> uploadFile(File file, {String? folder}) async {
    try {
      final fileName = path.basename(file.path);
      final ref = _storage
          .ref()
          .child(folder ?? 'uploads')
          .child('$fileName-${DateTime.now().millisecondsSinceEpoch}');
      final uploadTask = ref.putFile(file);
      final snapshot = await uploadTask;
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      throw Exception('Failed to upload file: $e');
    }
  }

  /// Upload multiple files
  Future<List<String>> uploadFiles(List<File> files, {String? folder}) async {
    List<String> urls = [];
    for (var file in files) {
      final url = await uploadFile(file, folder: folder);
      urls.add(url);
    }
    return urls;
  }
}

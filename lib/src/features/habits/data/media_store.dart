import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Copies picked media into the app's own storage.
///
/// A photo note must not point at wherever the picker put the file: that location is
/// a cache the OS is free to empty, and on Android a gallery URI can be revoked. So
/// the bytes are copied into the app's documents directory and the note stores a
/// *relative* path — an absolute path breaks the moment the app moves or is
/// reinstalled.
final class MediaStore {
  MediaStore({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;
  static const Uuid _uuid = Uuid();

  static const String folderName = 'media';

  /// Opens the gallery and returns the stored relative path, or null if cancelled.
  Future<String?> pickPhoto() async {
    final XFile? picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) {
      return null;
    }
    return store(File(picked.path), extension: _extensionOf(picked.name));
  }

  /// Copies [source] into the media folder, returning its relative path.
  Future<String?> store(File source, {String extension = 'jpg'}) async {
    final Directory folder = await mediaDirectory();
    final String name = '${_uuid.v4()}.$extension';
    final File target = File(
      '${folder.path}${Platform.pathSeparator}$name',
    );
    await source.copy(target.path);
    return '$folderName${Platform.pathSeparator}$name';
  }

  /// An absolute path inside the media folder for a new recording.
  ///
  /// Returned absolute because the recorder writes straight to it; the note stores the
  /// relative form, so a reinstall cannot orphan the row.
  Future<({String absolute, String relative})> newRecordingPath() async {
    final Directory folder = await mediaDirectory();
    final String name = '${_uuid.v4()}.m4a';
    return (
      absolute: '${folder.path}${Platform.pathSeparator}$name',
      relative: '$folderName${Platform.pathSeparator}$name',
    );
  }

  /// Turns a stored relative path back into a file.
  Future<File> resolve(String relativePath) async {
    final Directory documents = await getApplicationDocumentsDirectory();
    return File(
      '${documents.path}${Platform.pathSeparator}'
      '${relativePath.replaceAll('/', Platform.pathSeparator)}',
    );
  }

  Future<void> delete(String relativePath) async {
    final File file = await resolve(relativePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<Directory> mediaDirectory() async {
    final Directory documents = await getApplicationDocumentsDirectory();
    final Directory folder = Directory(
      '${documents.path}${Platform.pathSeparator}$folderName',
    );
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    return folder;
  }

  static String _extensionOf(String name) {
    final int dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) {
      return 'jpg';
    }
    return name.substring(dot + 1).toLowerCase();
  }
}

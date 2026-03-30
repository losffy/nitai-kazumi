import 'dart:io';

import 'package:kazumi/utils/logger.dart';

class FileSystemHelper {
  FileSystemHelper._();

  static Future<void> copyDirectory(
    Directory source,
    Directory destination,
  ) async {
    if (!await source.exists()) {
      return;
    }
    await destination.create(recursive: true);

    await for (final entity in source.list(recursive: false)) {
      final newPath =
          '${destination.path}${Platform.pathSeparator}${_nameOf(entity.path)}';
      if (entity is Directory) {
        await copyDirectory(entity, Directory(newPath));
      } else if (entity is File) {
        await File(newPath).parent.create(recursive: true);
        await entity.copy(newPath);
      }
    }
  }

  static Future<void> replaceDirectoryContents(
    Directory source,
    Directory destination,
  ) async {
    if (await destination.exists()) {
      await destination.delete(recursive: true);
    }
    await copyDirectory(source, destination);
  }

  static Future<void> openInFileManager(
    String path, {
    bool selectFile = false,
  }) async {
    try {
      final type = await FileSystemEntity.type(path);
      if (type == FileSystemEntityType.notFound) {
        return;
      }

      if (Platform.isWindows) {
        if (selectFile && type == FileSystemEntityType.file) {
          final arg = '/select,${path.replaceAll('/', r'\')}';
          await Process.start('explorer.exe', [arg], runInShell: true);
        } else {
          await Process.start(
            'explorer.exe',
            [path.replaceAll('/', r'\')],
            runInShell: true,
          );
        }
        return;
      }

      if (Platform.isMacOS) {
        if (selectFile && type == FileSystemEntityType.file) {
          await Process.start('open', ['-R', path]);
        } else {
          await Process.start('open', [path]);
        }
        return;
      }

      if (Platform.isLinux) {
        final target =
            type == FileSystemEntityType.file ? File(path).parent.path : path;
        await Process.start('xdg-open', [target]);
      }
    } catch (e, stackTrace) {
      KazumiLogger().w(
        'FileSystemHelper: open in file manager failed',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  static String _nameOf(String path) {
    return path.split(RegExp(r'[\\/]')).last;
  }
}
